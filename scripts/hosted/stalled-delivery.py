"""Require five real inferences, three cancels, one recovery and one clipboard receipt."""

import json
import os
from pathlib import Path
import re
import select
import subprocess
import time
from resources import report, rounded, sample

assert os.environ["GITHUB_ACTIONS"] == "true"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
app = Path("exercise.app/Contents/MacOS/LightTTS").resolve()
history = Path("stalled").resolve()
expected = json.loads(Path("expected.json").read_text())["parakeet-v3"]
env = dict(
    os.environ,
    EXPECTED=str(Path("expected.json").resolve()),
    LIGHTTTS_TEST_PASTE="1",
    LIGHTTTS_TEST_AUDIO=str(Path("short.wav").resolve()),
    LAB_HISTORY=str(history),
    LAB_STALL="1",
)
env.pop("LIGHTTTS_TEST_MODEL", None)
stages = [f"{op}-{i}" for i in range(1, 4) for op in ("before", "cancel")]
stages += ["before-4", "timeout", "before-5", "copied"]
p = subprocess.Popen([str(app)], env=env, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0)
seen = set()
leases = []
present = 0
start = time.monotonic()
try:
    for stage in stages:
        deadline = time.monotonic() + 120
        while True:
            assert select.select([p.stdout], [], [], max(0, deadline - time.monotonic()))[0], stage
            line = p.stdout.readline()
            assert line, ("exit", stage)
            if re.fullmatch(rb"LEASE [0-9] [0-9] [0-9] [0-9]\n", line):
                row = list(map(int, line.split()[1:]))
                leases.append(row)
                report("stall.leases", row)
            if re.fullmatch(rb"FAULT [0-9]{1,4}\n", line):
                report("stall.fault", int(line.split()[-1]))
                raise AssertionError(stage)
            if line.startswith(b"CHECK "):
                assert line.strip() == b"CHECK " + stage.encode(), stage
                break
        result = subprocess.run(["pgrep", "-P", str(p.pid)], capture_output=True)
        assert result.returncode in (0, 1)
        pids = [int(pid) for pid in result.stdout.split()]
        alive = pids[0] if len(pids) == 1 else None
        present += int(alive is not None)
        seen.update(pids)
        report(
            "stall." + stage,
            [
                len(seen),
                len(pids),
                round(time.monotonic() - start, 2),
                rounded(sample(p.pid)),
                rounded(sample(alive)) if alive else [],
            ],
        )
    assert p.wait(timeout=25) == 0
    assert leases == [[i, i, i, 0] for i in [1, 2, 3, 5]]
    assert len(seen) == 1 and present == len(stages)
    for pid in seen:
        try:
            os.kill(pid, 0)
        except ProcessLookupError:
            continue
        raise AssertionError("orphan")
    items = json.loads((history / "history.json").read_text())
    files = list((history / "Recordings").glob("*.wav"))
    pcm = Path("short.pcm").read_bytes()
    assert len(items) == len({i["id"] for i in items}) == len(files) == 2
    assert all(i["text"] == expected for i in items)
    assert {f.name for f in files} == {i["audioFile"] for i in items}
    assert all(f.read_bytes()[44:] == pcm for f in files)
    report("stall.complete", [5, 3, 1, 1, 2, 0])
finally:
    if p.poll() is None:
        p.kill()
        p.wait(timeout=10)
