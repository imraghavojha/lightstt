"""Check both sides of Shift-to-send. Emit only timing offsets and counters."""

import json
import os
import re
import subprocess
import sys

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
failures = []
trials = 0
for trial in range(36):
    modes = ["sendnormal", "sendlate", "sendlater"]
    if trial % 4 == 1:
        modes += ["sendslow", "senddeferred"]
    for i, mode in enumerate(modes):
        trials += 1
        proc = subprocess.run(
            sys.argv[1:], env=dict(os.environ, LAB_PASTE=mode), timeout=18, capture_output=True
        )
        rows = {}
        for line in proc.stdout.splitlines():
            if re.fullmatch(rb"LAB paste\.[a-z]+ [\[\]0-9, ]+", line):
                _, key, value = line.decode().split(maxsplit=2)
                rows[key] = json.loads(value)
        timing = rows.get("paste.timings", [])
        result = rows.get("paste.target", [])
        print("LAB shift." + mode[4:], json.dumps([trial, timing, result]))
        sent = int(i < 3)
        if (
            proc.returncode != 0
            or rows.get("paste.evidence") != [0, 1, 1, 0, 1]
            or len(result) != 6
            or result[:3] != [1, sent, 1]
            or result[-1] != sent
            or len(timing) != 5
            or (sent and not timing[0] <= timing[1] <= timing[2] <= timing[0] + 550)
            or (not sent and (timing[2] or timing[3] >= timing[1]))
        ):
            failures.append([trial, i])
print("LAB shift.summary", [trials, len(failures)])
assert not failures, failures
