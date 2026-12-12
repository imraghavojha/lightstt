"""Aggregate retention of fixed framework labels only."""

import re, os, subprocess, sys, select
from pathlib import Path
from resources import report, sample, rounded

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
process = subprocess.Popen(["./controls"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0)
rows = []
while True:
    assert select.select([process.stdout], [], [], 25)[0]
    line = process.stdout.readline()
    if not line:
        break
    if re.fullmatch(rb"WINDOW \d+ \d+ \d+\n", line):
        window = list(map(int, line.split()[1:]))
        continue
    if not re.fullmatch(rb"SNAP \d+ \d+ \d+ \d+\n", line):
        continue
    k, m, i, alive = map(int, line.split()[1:])
    assert i != 2 or window[:2] == [k, m]
    obs = sample(process.pid)
    heap = subprocess.run(
        ["/usr/bin/heap", str(process.pid)], capture_output=True, check=True, timeout=12
    ).stdout
    counts = [0] * 6
    for row in heap.splitlines():
        entry = re.match(rb"^\s*([\d,]+)\s+([\d,]+)\s+([\d,.]+)\s+(\S+)", row)
        if not entry:
            continue
        n, sz = (int(x.replace(b",", b"")) for x in entry.groups()[:2])
        counts[0] += n
        counts[1] += sz
        for j, word in enumerate(
            [b"NSKeyValueDependency", b"NSKeyValueDependencyContext", b"__NSMallocBlock__", b"NSWindow"]
        ):
            if entry[4] == word:
                counts[2 + j] += n
    assert counts[0] > 1000
    report("control.counts", [k, m, i, alive, window[2] if i == 2 else -1, *counts, *rounded(obs)])
    rows.append([k, m, i])
    Path("sampled").touch()
assert process.wait(timeout=8) == 0
assert rows == [[k, m, i] for k in range(4) for m in range(14) for i in range(3)]
