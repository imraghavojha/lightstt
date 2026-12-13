"""No external helper or download. Verify our own process tree only."""

import os, signal, sys, subprocess, time
from pathlib import Path

root = Path(sys.argv[1])


def trial(n, case):
    marker = root / f"marker-{n}"
    cmd = [str(root / "Check"), str(marker)]
    if case not in ("ok", "reject", "crash"):
        cmd.append("stop")
    begin = time.monotonic()
    p = subprocess.Popen(
        cmd,
        env=dict(os.environ, TEST_MARKER=str(marker), MODE=case),
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    try:
        try:
            status = p.wait(timeout=3.5)
        except subprocess.TimeoutExpired:
            print("FAIL cancel waited over 3.5 seconds", case, flush=True)
            status = p.wait(timeout=12)
            raise AssertionError("quit blocked by download")
        assert status == 0, (case, status)
        assert marker.exists(), ("missing launch", case)
        child = int(marker.read_text())
        try:
            os.kill(child, 0)
        except ProcessLookupError:
            pass
        else:
            raise AssertionError(("unreaped child", case))
        return time.monotonic() - begin
    finally:
        if p.poll() is None:
            p.kill()
            p.wait()


samples = [
    trial(i, c)
    for i, c in enumerate(
        ["ok", "graceful", "ignore", "reject", "crash"] + ["race", "graceful", "ok"] * 24 + ["ignore"]
    )
]
# Child.c checks the actual inherited disposition before installing its own
# stubborn-child handler. This launch emulates a parent that ignores TERM.
previous = signal.signal(signal.SIGTERM, signal.SIG_IGN)
try:
    samples.append(trial(len(samples), "ok"))
finally:
    signal.signal(signal.SIGTERM, previous)
print(
    "PASS",
    len(samples),
    "download exits, repeated cancellations, hard stops and reaping. Longest ms",
    round(1000 * max(samples)),
)
