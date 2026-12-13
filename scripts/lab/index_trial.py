"""Compare the pinned per-row writer with the new release writer, including verification."""

import json
from pathlib import Path
import select
import statistics
import subprocess
import sys
import time

assert __debug__
if sys.platform == "darwin":
    from resources import sample, report
else:
    assert sys.platform.startswith("linux")

    def sample(pid):
        # Linux mode records CPU across all publisher threads using the
        # process clock while the child is stopped at the protocol marker.
        cpu = time.clock_gettime_ns(((~pid) << 3) | 2) * 1e-6
        status = Path(f"/proc/{pid}/status").read_text()

        def size(key):
            return int(status.split(key + ":")[1].split()[0]) / 1024

        return [cpu, 0, 0, 0, None, size("VmHWM"), size("VmRSS")]

    def report(label, values):
        print("LAB", label, json.dumps(values), flush=True)


def run(arm, rows, repeats, trials):
    p = subprocess.Popen(
        [f"./writer{arm}", "verified", str(rows), str(repeats), str(trials)],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
    )
    try:

        def read():
            assert select.select([p.stdout], [], [], 75)[0]
            return p.stdout.readline().strip()

        assert read() == b"READY"
        start = sample(p.pid)
        p.stdin.write(b"begin\n")
        p.stdin.flush()
        result, count, times = read().split(None, 2)
        end = sample(p.pid)
        assert result == b"DONE"
        p.stdin.write(b"verify\n")
        p.stdin.flush()
        assert p.wait(timeout=30) == 0
        t = json.loads(times)
        assert len(t) == trials
        timing = [
            t[0],
            statistics.median(t[1:]),
            sorted(t)[(95 * trials + 99) // 100 - 1],
            (end[0] - start[0]) / trials,
        ]
        report(
            "index.pair",
            [rows, repeats, trials, arm, int(count)]
            + [round(v, 4) if v is not None else None for v in timing + end[4:7]],
        )
        return int(count)
    finally:
        if p.poll() is None:
            p.kill()
            p.wait()


for size, repeat, count in [(10, 3, 140), (100, 4, 96), (500, 4, 80), (500, 100, 36), (500, -100, 36)]:
    for index in range(6):
        first = (size + index) % 2
        a = run(first, size, repeat, count)
        b = run(1 - first, size, repeat, count)
        assert a == b
