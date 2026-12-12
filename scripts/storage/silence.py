"""Compare exact PCM in the old and new stores, in reversed pairs."""

import json
import os
from pathlib import Path
import select
import subprocess
import sys

if sys.platform == "darwin":
    from resources import sample, delta, report
else:

    def report(key, data):
        print("LAB", key, json.dumps(data, separators=(",", ":")), flush=True)

    def sample(pid):
        lines = (Path("/proc") / str(pid) / "status").read_text().splitlines()
        mem = {s.split(":")[0]: int(s.split()[1]) / 1024 for s in lines if s.startswith("Vm")}
        return [mem["VmRSS"], mem["VmHWM"]]

    def delta(a, b):
        return b


def trial(name, seconds, mode):
    p = subprocess.Popen(
        ["./" + name, str(seconds), str(mode)], stdin=subprocess.PIPE, stdout=subprocess.PIPE, bufsize=0
    )
    costs = []
    try:
        for step in range(3):
            assert select.select([p.stdout], [], [], 20)[0]
            row = json.loads(p.stdout.readline())
            assert row[0] == step
            costs.append(sample(p.pid))
            if step == 1:
                assert len(row) == 4 and row[1] == seconds * 16000
                ns = row[2:]
            p.stdin.write(b".")
        assert p.wait(timeout=10) == 0
        report(
            "silence." + name,
            [seconds, mode, ns, costs[0], delta(costs[0], costs[1]), delta(costs[0], costs[2])],
        )
    finally:
        if p.poll() is None:
            p.kill()
            p.wait()


for seconds in (60, 600, 3600):
    for mode in (0, 1, 2):
        for name in ["previous", "candidate", "candidate", "previous"] * 2:
            trial(name, seconds, mode)
