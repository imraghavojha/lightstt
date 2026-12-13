"""Bounded menu-switch trials on the signed application and two real local models."""

import ctypes
import json
import os
from pathlib import Path
import re
import select
import subprocess
import time
import sys

from resources import report, rounded, sample, cpu_unit

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
children = ctypes.CDLL("./children.dylib")
assert sys.argv[1:] in ([], ["--reprocess"])
reprocess = bool(sys.argv[1:])
trial = "retry" if reprocess else "rotation"
root = Path(trial + "-history").resolve()
expected = json.loads(Path("expected.json").read_bytes())
assert len(expected) == 2 and not root.exists()
env = dict(
    os.environ,
    LAB_REPORTS=str(Path.cwd()),
    EXPECTED=str(Path("expected.json").resolve()),
    PCM=str(Path("short.pcm").resolve()),
    LIGHTTTS_TEST_AUDIO=str(Path("short.wav").resolve()),
    LIGHTTTS_TEST_PASTE="1",
    LAB_HISTORY=str(root),
    LAB_ROTATIONS=str(int(not reprocess)),
    LAB_REPROCESS=str(int(reprocess)),
)
env.pop("LIGHTTTS_TEST_MODEL", None)
app = subprocess.Popen(
    ["exercise.app/Contents/MacOS/LightTTS"],
    env=env,
    bufsize=0,
    stdout=subprocess.PIPE,
    stderr=subprocess.DEVNULL,
)
seen = set()
peak = [0, 0, 0]
races = 0
scans = 0


def measure():
    global races, scans
    entries = (ctypes.c_int * 32)()
    size = children.workers(app.pid, entries, len(entries))
    assert 0 <= size < len(entries)
    pids = [p for p in entries[:size] if p > 0]
    seen.update(pids)
    scans += 1
    peak[0] = max(peak[0], len(pids))
    try:
        rows = [sample(app.pid)] + [sample(pid) for pid in pids]
    except RuntimeError:
        races += 1  # a short-lived process exited between enumeration and reading its counters
        return []
    for dest, index in enumerate((4, 6), 1):
        peak[dest] = max(peak[dest], sum(row[index] for row in rows))
    return rows


def events():
    waiting = b""
    deadline = time.monotonic() + 150
    while True:
        assert time.monotonic() < deadline, "no progress"
        if not select.select([app.stdout], [], [], 0.015)[0]:
            measure()
            continue
        value = os.read(app.stdout.fileno(), 8192)
        assert value, "application exited before a checkpoint"
        waiting += value
        assert len(waiting) <= 32768
        while b"\n" in waiting:
            line, waiting = waiting.split(b"\n", 1)
            if re.fullmatch(rb"FAULT [0-9]+", line):
                report(trial + ".fault", int(line.split()[1]))
                raise AssertionError("hosted assertion")
            if line.startswith((b"CHECK ", b"ROTATE ", b"RETRY ")):
                deadline = time.monotonic() + 150
                yield line


def live(it):
    schedule = []
    for i in range(40):
        assert next(it) == f"CHECK cycle-{i}".encode()
        peak[:] = [0, 0, 0]
        row = next(it)
        assert re.fullmatch(rb"ROTATE [0-9]+ [0-4] [01] [0-9]+ [0-9]+", row)
        n, mode, model, elapsed, ready = map(int, row.split()[1:])
        assert n == i and mode == (i // 2) % 5 and 0 < elapsed <= ready
        assert model == (i % 2 if mode in [2, 3] else 1 - i % 2)
        schedule.append(["parakeet-v3", "whisper-tiny.en"][model])
        assert next(it) == f"CHECK settled-{i}".encode()
        rows, retired, total = costs()
        report("rotation.billed", [n, rounded(retired), rounded(total)])
        report(
            "rotation.row",
            [n, mode, model, elapsed, ready, rounded(peak), *[rounded(row) for row in rows]],
        )
    return schedule


def costs():
    rows = measure()
    assert len(rows) == 2, "missing or extra resident engine"
    reaped = (ctypes.c_uint64 * 3)()
    assert children.retired(app.pid, reaped) == 0
    retired = [reaped[0] * cpu_unit / 1e6, reaped[1], reaped[2]]
    total = [sum(parts) for parts in zip(retired, rows[0][:3], rows[1][:3])]
    return rows, retired, total


def reprocess_history(it):
    assert next(it) == b"CHECK begin"
    before = costs()[2]
    (original,) = json.loads((root / "history.json").read_bytes())
    models = ["parakeet-v3", "whisper-tiny.en"]
    source = Path("short.pcm").read_bytes()
    for i in range(20):
        assert next(it) == f"CHECK case-{i}".encode()
        peak[:] = [0, 0, 0]
        row = next(it)
        assert re.fullmatch(rb"RETRY [0-9]+ [01] [0-9]+ [0-9]+", row)
        n, model, us, ready = map(int, row.split()[1:])
        assert n == i and model == 1 - (i // 2) % 2 and ready >= us > 0
        assert next(it) == f"CHECK settled-{i}".encode()
        after = costs()[2]
        diff = [b - a for a, b in zip(before, after)]
        report("retry.row", [i, model, us, ready, rounded(peak), rounded(diff)])
        assert min(diff) >= -0.01
        before = after
        (item,) = json.loads((root / "history.json").read_bytes())
        assert item["id"] == original["id"] and item["text"] == expected[models[model]]
        assert item["audioFile"] == original["audioFile"]
        assert (root / "Recordings" / item["audioFile"]).read_bytes()[44:] == source
    return [models[model]]


it = events()
try:
    assert next(it) == b"CHECK ready"
    schedule = reprocess_history(it) if reprocess else live(it)
    assert next(it) == b"CHECK quit"
    assert app.wait(timeout=30) == 0
    if reprocess:
        assert len(seen) == 11, "missing or extra model worker"
    else:
        assert len(seen) >= 41, "helper changes were not observed"
    for pid in seen:
        try:
            os.kill(pid, 0)
        except ProcessLookupError:
            continue
        raise AssertionError("retired helper still present")
    items = json.loads((root / "history.json").read_bytes())
    assert len(items) == len(set(row["id"] for row in items)) == len(schedule)
    files = list((root / "Recordings").glob("*.wav"))
    assert len(files) == len(schedule) and {p.name for p in files} == {
        item["audioFile"] for item in items
    }
    assert all(p.read_bytes()[44:] == Path("short.pcm").read_bytes() for p in files)
    assert [v["text"] for v in reversed(items)] == [expected[k] for k in schedule]
    report(trial + ".complete", [len(schedule), len(seen), scans, races, 0])
finally:
    if app.poll() is None:
        app.kill()
        app.wait()
