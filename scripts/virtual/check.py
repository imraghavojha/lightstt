"""Run the actual application with a test observer. Preserve AUHAL input and converted data."""

import os, re, subprocess, sys
from pathlib import Path

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
levels = os.getenv("LEVELS") == "1"
rate = os.getenv("RATE") == "1"
profile = os.getenv("PROFILE") == "1"
if len(sys.argv) == 2:
    from instrument import install

    install(Path(sys.argv[1]))
    sys.exit(0)

program = sys.argv[2]
result = subprocess.Popen(
    [
        program,
        "--ui-fixture",
        "-soundEffects",
        "Off",
        "-recordingSound",
        "None",
        "-increaseMicVolume",
        "YES" if levels else "NO",
        "-recordingWindow",
        "Mini",
    ],
    env=dict(os.environ, VIRTUAL_RUNNER="yes", LIGHTTTS_TEST_MODEL="uninstalled"),
    stdout=subprocess.PIPE,
    stderr=subprocess.DEVNULL,
)
try:
    stdout, _ = result.communicate(timeout=145)
except subprocess.TimeoutExpired as exc:
    # Keep the last verified fixture event, even on a deadlock. Only count
    # known frame names from our own app. Never export a crash dump or stack.
    for line in (exc.stdout or b"").splitlines():
        if re.fullmatch(rb"LAB signals\.[a-z]+ \[[0-9, \-]+\]", line):
            print(line.decode(), flush=True)
    try:
        report = Path(sys.argv[1]) / "hang.txt"
        stack = subprocess.run(
            ["sample", str(result.pid), "1", "-file", str(report)], capture_output=True, timeout=10
        )
        if stack.returncode == 0:
            symbols = [
                "AudioObjectGetPropertyData",
                "AudioObjectSetPropertyData",
                "AddPropertyListener",
                "RemovePropertyListener",
                "InputInventoryReader",
                "Task.sleep",
                "Profile.change",
                "Profile.readback",
                "Profile.lookupCost",
                "InputCatalogue.refresh",
                "InputDeviceDescriptor",
                "SignalExercise.wait",
                "CGEvent",
                "dispatch_sync",
                "mach_msg",
                "Profile.run",
            ]
            summary = report.read_text(errors="replace")
            print("LAB signals.stacks", [summary.count(k) for k in symbols], flush=True)
    finally:
        result.kill()
        result.wait()
    raise AssertionError("virtual input deadline") from None
rows = [
    line for line in stdout.splitlines() if re.fullmatch(rb"LAB signals\.[a-z]+ \[[0-9, \-]+\]", line)
]
for line in rows:
    print(line.decode())
if levels:
    assert result.returncode == 0 and rows[-1] == b"LAB signals.levels [36, 0]", result.returncode
    assert len([line for line in rows if line.startswith(b"LAB signals.adjusted ")]) == 36
    assert len([line for line in rows if line.startswith(b"LAB signals.actual ")]) == 12
    assert rows.count(b"LAB signals.stale [2]") == 1
    assert rows.count(b"LAB signals.silent [18]") == 1
    sys.exit(0)
if os.getenv("RAW_AUDIT") == "1":
    import json

    sources = [
        json.loads(line.split(maxsplit=2)[2]) for line in rows if line.startswith(b"LAB signals.source ")
    ]
    rows = [line for line in rows if not line.startswith(b"LAB signals.source ")]
    assert len(sources) == 40 and all(len(s) == 13 and min(s[5:8]) > 0 for s in sources)
    audit = [
        json.loads(line.split(maxsplit=2)[2]) for line in rows if line.startswith(b"LAB signals.raw ")
    ]
    assert len(audit) == 40 and all(len(row) == 11 and row[-2:] == [1, 1] for row in audit)
    rows = [line for line in rows if not line.startswith(b"LAB signals.raw ")]
    takes = [
        json.loads(line.split(maxsplit=2)[2]) for line in rows if line.startswith(b"LAB signals.take ")
    ]
    assert all(a[0] == s[0] and s[7] >= a[2] for a, s in zip(audit, sources))
    assert len(takes) == 40 and all(a[0] == t[5] and a[2] == t[6] for a, t in zip(audit, takes))
    # A repeated frequency may disguise a skipped period. Report the driver
    # and callback clocks separately and keep discontinuities as test failures
    # even when the short-window frequency checks or PCM comparison passed.
    clocks = [sum(s[8] for s in sources), sum(a[3] for a in audit)]
    phase = [sum(a[6] for a in audit), sum(a[8] for a in audit)]
    print("LAB signals.continuity", clocks + phase, flush=True)
    assert clocks == [0, 0] and phase == [0, 0], "driver, rendered clock or signal discontinuity"

if os.getenv("DUAL") == "1":
    refused = [line for line in rows if line == b"LAB signals.refused [1]"]
    assert len(refused) == (40 if os.environ["INJECT"] == "failure" else 0)
    drained = [line for line in rows if line == b"LAB signals.empty [1]"]
    assert len(drained) == len(refused)
    rows = [line for line in rows if line not in refused and line not in drained]
if rate:
    index = 1 if os.environ["RATE_MODE"] == "direct" else 0
    assert result.returncode == 0 and rows[-1] == f"LAB signals.rate [{index}, 4, 0]".encode(), (
        result.returncode
    )
    assert len([line for line in rows if line.startswith(b"LAB signals.ratecut ")]) == 4
    sys.exit(0)
if profile:
    assert result.returncode == 0 and rows[-1] == b"LAB signals.profile [6, 0]", result.returncode
    assert len([line for line in rows if line.startswith(b"LAB signals.recovered ")]) == 4
    sys.exit(0)
assert result.returncode == 0 and len(rows) == 41 and rows[-1] == b"LAB signals.totals [40, 0]", (
    result.returncode
)
