"""Compare scheduler choices and verify priority at inference entry on two supported engines."""
import re
from collections import defaultdict
from pathlib import Path
import json
import os
import random
import select
import subprocess
import sys
import time
from resources import sample, delta, summary, report

catalog = json.loads((Path(sys.argv[2]) / "Sources/LightTTSCore/Resources/models.json").read_text())
rng = random.Random(703702366)
arms = ["stock", "twin", "utility", "high"]

order = [0, 1, 3, 2]
clips = ["brief", "short", "medium", "short", "long"]
paths = {clip: str(Path(clip + ".pcm").resolve()) for clip in clips}
assert "VECLIB_MAXIMUM_THREADS" not in os.environ
report("limits", [len(paths), len(arms), os.cpu_count(), 4])


class Worker:
    def __init__(self, arm):
        env = dict(os.environ)
        env["MallocLargeCache"]="0"
        env["LAB_SCHEDULER"]=arm
        self.observed=defaultdict(int)
        probe, result = os.pipe()
        self.probe = os.fdopen(probe,"rb",buffering=0)
        env["LAB_PRIORITY_FD"]=str(result)
        read, write = os.pipe()
        self.pipe = os.fdopen(read, "rb", buffering=0)
        env["LIGHTTTS_REPLY_FD"] = str(write)
        self.arm = arm
        self.start = time.monotonic()
        self.process = subprocess.Popen(
            [sys.argv[1]],
            stdin=subprocess.PIPE,
            stdout=subprocess.DEVNULL,
            bufsize=0,
            stderr=subprocess.DEVNULL,
            pass_fds=(write,result),
            env=env,
        )
        os.close(write)
        os.close(result)
        self.index = 0

    def request(self, action, **fields):
        self.index += 1
        self.process.stdin.write(
            json.dumps(dict(id=str(self.index), action=action, **fields)).encode() + b"\n"
        )
        self.process.stdin.flush()
        assert select.select([self.pipe], [], [], 90)[0], "request did not finish"
        reply = json.loads(self.pipe.readline())
        assert reply["id"] == str(self.index) and not reply.get("error"), "worker failure"
        if action=="transcribe":
            assert select.select([self.probe],[],[],2)[0]
            policy=self.probe.readline()
            valid=re.fullmatch(rb"POLICY (\d+) (\d+)\n",policy)
            assert valid, "absent priority observation"
            self.observed[(int(valid[1]),int(valid[2]))]+=1
        return reply.get("text")

    def close(self):
        self.process.stdin.close()
        assert self.process.wait(timeout=15) == 0 and self.pipe.read(1) == b""
        self.pipe.close()
        self.probe.close()
        assert sum(self.observed.values())==21
        report("policy."+self.arm,[[*k,n] for k,n in sorted(self.observed.items())])

    def abort(self):
        if self.process.poll() is None:
            self.process.kill()
            self.process.wait()


for name in ["parakeet-v3", "whisper-tiny.en"]:
    model = next(m for m in catalog if m["id"] == name)
    reference = {}
    values = defaultdict(list)
    ratios = defaultdict(list)
    completed = 0
    for epoch in range(4):
        workers = {}
        queued = clips * 4
        rng.shuffle(queued)
        try:
            for i in order:
                arm = arms[(i + epoch) % 4]
                w = workers[arm] = Worker(arm)
                w.request("warm", model=model)
                ready = time.monotonic()
                text = w.request("transcribe", audio=paths["short"])
                end = time.monotonic()
                assert text and text.strip() and reference.setdefault("short", text.encode()) == text.encode()
                report(
                    name + ".cold." + arm,
                    [
                        epoch,
                        round(1000 * (ready - w.start), 3),
                        round(1000 * (end - ready), 3),
                        [round(x, 4) for x in sample(w.process.pid)],
                    ],
                )
                completed += 1
            for j, clip in enumerate(queued):
                group = {}
                for i in order:
                    arm = arms[(i + epoch + j) % 4]
                    w = workers[arm]
                    before = sample(w.process.pid)
                    start = time.monotonic()
                    text = w.request("transcribe", audio=paths[clip])
                    elapsed = 1000 * (time.monotonic() - start)
                    after = sample(w.process.pid)
                    assert text and text.strip() and reference.setdefault(clip, text.encode()) == text.encode(), (
                        "result changed"
                    )
                    group[arm] = [round(elapsed, 3), *delta(before, after)]
                    values[arm].append(group[arm])
                    completed += 1
                for arm in arms:
                    ratios[arm].append([a / b for a, b in zip(group[arm][:2], group["stock"][:2])])
                report(name + ".group", [epoch, j, clip, *[group[arm][:2] for arm in arms]])
            for w in workers.values():
                w.close()
        finally:
            for w in workers.values():
                w.abort()
    for arm in arms:
        assert len(values[arm]) == 80
        report(name + ".aggregate." + arm, summary(values[arm]))
        report(name + ".relative." + arm, summary(ratios[arm]))
        report(name + ".cpu." + arm, round(sum(v[1] for v in values[arm]), 3))
    assert completed == 336 and len(reference) == 4
    report(name + ".complete", [completed, 0])
