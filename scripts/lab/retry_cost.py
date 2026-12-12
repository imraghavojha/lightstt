"""Paired Library warm-load and borrowed-client trials on signed apps."""

import sys

import ctypes
import json
import os
from pathlib import Path
import re
import select
import subprocess
import time

from resources import report, rounded, sample, cpu_unit

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
children = ctypes.CDLL("./children.dylib")
run = int(sys.argv[1])
product = sys.argv[2]
assert ["control", "candidate", "candidate", "control"][run] == product
root = Path("trial-" + str(run)).resolve()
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
    LAB_REPROCESS="1",
)
env.pop("LIGHTTTS_TEST_MODEL", None)
app = subprocess.Popen(
    [product + ".app/Contents/MacOS/LightTTS"],
    env=env,
    bufsize=0,
    stdout=subprocess.PIPE,
    stderr=subprocess.DEVNULL,
)
seen = set()
current = []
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
                report("retry.fault", int(line.split()[1]))
                raise AssertionError("hosted assertion")
            if line.startswith((b"CHECK ", b"RETRY ")):
                deadline = time.monotonic() + 150
                yield line


def settled():
    rows = measure()
    assert len(rows) == 2, "missing or extra worker after request"
    reaped = (ctypes.c_uint64 * 3)()
    assert children.retired(app.pid, reaped) == 0
    retired = [reaped[0] * cpu_unit / 1e6, reaped[1], reaped[2]]
    return [sum(parts) for parts in zip(retired, rows[0][:3], rows[1][:3])]


it = events()
models = ["parakeet-v3", "whisper-tiny.en"]
try:
    assert next(it) == b"CHECK ready"
    assert next(it) == b"CHECK begin"
    before = settled()
    original = json.loads((root / "history.json").read_bytes())
    assert len(original) == 1 and original[0]["text"] == expected[models[0]]
    source = Path("short.pcm").read_bytes()
    for i in range(20):
        assert next(it) == f"CHECK case-{i}".encode()
        peak[:] = [0, 0, 0]
        row = next(it)
        assert re.fullmatch(rb"RETRY [0-9]+ [01] [0-9]+ [0-9]+", row)
        n, model, us, ready = map(int, row.split()[1:])
        assert n == i and model == 1 - (i // 2) % 2 and ready >= us > 0
        assert next(it) == f"CHECK settled-{i}".encode()
        after = settled()
        diff = [b - a for a, b in zip(before, after)]
        report("retry.row", [run, i, model, us, ready, rounded(peak), rounded(diff)])
        assert min(diff) >= -0.01
        before = after
        entries = json.loads((root / "history.json").read_bytes())
        assert len(entries) == 1 and entries[0]["id"] == original[0]["id"]
        assert entries[0]["text"] == expected[models[model]], "wrong model or damaged history"
        assert entries[0]["audioFile"] == original[0]["audioFile"]
        assert (root / "Recordings" / entries[0]["audioFile"]).read_bytes()[44:] == source
    assert next(it) == b"CHECK quit"
    assert app.wait(timeout=30) == 0
    for pid in seen:
        try:
            os.kill(pid, 0)
        except ProcessLookupError:
            continue
        raise AssertionError("worker outlived application")
    assert len(list((root / "Recordings").glob("*.wav"))) == 1
    report("retry.complete", [run, len(seen), scans, races, *rounded(before)])
    assert len(seen) >= 11
    if product == "candidate":
        assert len(seen) == 11, "superfluous helper"
finally:
    if app.poll() is None:
        app.kill()
        app.wait()
