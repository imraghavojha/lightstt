"""Counterbalanced, retained, release engines with the same private audio transport as the app.

Re-use the same unlinked fd only between completed commands. Exercise model load
and replacement at the process boundary. Neither audio nor responses leave the job.
"""

from collections import defaultdict
from pathlib import Path
import json
from itertools import permutations
import os
import random
import select
import signal
import sys
import tempfile
from time import monotonic, sleep
from resources import sample, delta, rounded, summary, report

catalog = json.loads((Path(sys.argv[2]) / "Sources/LightTTSCore/Resources/models.json").read_text())
arms = ["stock", "compact", "uncached"]
assert "MallocSpaceEfficient" not in os.environ and "MallocLargeCache" not in os.environ
rng = random.Random(211006)
clips = ["brief", "short", "medium", "long", "brief", "short", "medium", "short"]
inputs = {x: Path(x + ".pcm").read_bytes() for x in clips}
inputs["extended"] = (inputs["long"] + inputs["short"] + inputs["medium"]) * 4
report("duration_s", {x: len(v) / 64000 for x, v in inputs.items()})
assert len(inputs["extended"]) > 90 * 64000


class Worker:
    def __init__(self, arm):
        self.index = 0
        self.audio = tempfile.TemporaryFile()
        env = dict(os.environ, LIGHTTTS_REPLY_FD="3", LIGHTTTS_PCM_FD="4")
        if arm == "compact":
            env["MallocSpaceEfficient"] = "1"
        elif arm == "uncached":
            env["MallocLargeCache"] = "0"
        # First reserve descriptors 3 and 4 against in-order dup2 collisions.
        with open(os.devnull, "r+b") as null, open(os.devnull) as guard_fd:
            rd, send = os.pipe()
            read, wr = os.pipe()
            audio = os.dup(self.audio.fileno())
            assert min(rd, wr, audio) > 4
            actions = [
                (os.POSIX_SPAWN_DUP2, src, dst)
                for src, dst in [(rd, 0), (null.fileno(), 1), (null.fileno(), 2), (wr, 3), (audio, 4)]
            ]
            self.start = monotonic()
            self.pid = os.posix_spawn(sys.argv[1], [sys.argv[1]], env, file_actions=actions)
            for fd in (rd, wr, audio):
                os.close(fd)
        self.command = os.fdopen(send, "wb", buffering=0)
        self.pipe = os.fdopen(read, "rb", buffering=0)

    def request(self, action, **fields):
        self.index += 1
        data = json.dumps(dict(id=str(self.index), action=action, **fields)).encode() + b"\n"
        assert self.command.write(data) == len(data)
        assert select.select([self.pipe], [], [], 120)[0], "request timed out"
        reply = json.loads(self.pipe.readline())
        assert reply["id"] == str(self.index) and not reply.get("error"), "worker failed"
        return reply.get("text")

    def transcribe(self, name):
        buf = inputs[name]
        fd = self.audio.fileno()
        assert os.fstat(fd).st_size == 0
        assert os.pwrite(fd, buf, 0) == len(buf)
        before = sample(self.pid)
        start = monotonic()
        text = self.request("transcribe", sharedFrames=len(buf) // 4)
        elapsed = (monotonic() - start) * 1000
        after = sample(self.pid)
        assert text and text.strip() and os.fstat(fd).st_size == 0
        assert text == reference.setdefault(name, text), "content changed"
        return [round(elapsed, 3), *delta(before, after)]

    def close(self):
        self.command.close()
        assert select.select([self.pipe], [], [], 15)[0] and self.pipe.read(1) == b""
        _, code = os.waitpid(self.pid, 0)
        self.pid = None
        assert code == 0, "abnormal shutdown"
        self.pipe.close()
        self.audio.close()

    def abort(self):
        if self.pid is not None:
            os.kill(self.pid, signal.SIGKILL)
            os.waitpid(self.pid, 0)


for model_name in ["parakeet-v3", "whisper-tiny.en"]:
    model = next(m for m in catalog if m["id"] == model_name)
    reference = {}
    metrics = defaultdict(list)
    ratios = defaultdict(list)
    orders = list(permutations(arms))
    for epoch, order in enumerate(orders):
        workers = {}
        plan = clips * 2
        rng.shuffle(plan)
        plan = ["short", *plan, "extended", "short", "short"]
        try:
            for arm in order:
                w = workers[arm] = Worker(arm)
                w.request("warm", model=model)
                metrics[arm + ".load"].append([(monotonic() - w.start) * 1000, *sample(w.pid)])
            for i, name in enumerate(plan):
                phase = "first" if not i else "extended" if name == "extended" else "warm"
                group = {}
                for arm in orders[(epoch + i + 1) % len(orders)]:
                    row = group[arm] = workers[arm].transcribe(name)
                    metrics[arm + "." + phase].append(row)
                for arm in arms[1:]:
                    ratios[arm].append([a / b for a, b in zip(group[arm][:2], group["stock"][:2])])
                report(model_name + ".trial", [epoch, i, name, *[group[a] for a in arms]])
            sleep(2)
            for arm, w in workers.items():
                metrics[arm + ".settled"].append(sample(w.pid))
                w.close()
        finally:
            for w in workers.values():
                w.abort()
    for key, rows in metrics.items():
        report(model_name + "." + key, summary(rows))
    for arm in arms:
        rows = metrics[arm + ".warm"]
        assert len(rows) == 108
        report(model_name + ".warm_cpu." + arm, round(sum(v[1] for v in rows), 3))
    assert len(reference) == len(inputs)
    for arm in arms[1:]:
        assert len(ratios[arm]) == 120
        report(model_name + ".ratio." + arm, summary(ratios[arm]))
    report(model_name + ".complete", [120, len(arms), len(reference), 0])
