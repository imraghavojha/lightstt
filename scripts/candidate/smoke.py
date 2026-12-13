"""Exercise extracted, sealed app bundles on an empty hosted VM. Never print user data."""

import hashlib
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import time

assert __debug__ and os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
assert os.environ["GITHUB_ACTIONS"] == "true" and sys.platform == "darwin"
assert subprocess.check_output(["uname", "-m"]).strip() == b"arm64"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
work = Path(os.environ["RUNNER_TEMP"])
directory = Path.home() / "Library/Application Support/LightTTS-Local-Traces"
assert not directory.exists()
source = Path(sys.argv[1])
sha = os.environ["GITHUB_SHA"]
domain = "com.lighttts.app"
canary = "synthetic-uid-omitted-631"
journal = directory / "local-0.jsonl"


def require(predicate, timeout, message):
    start = time.monotonic()
    while time.monotonic() < start + timeout:
        if predicate():
            return
        time.sleep(0.1)
    raise RuntimeError(message)


def defaults(*args):
    return subprocess.run(["defaults", args[0], domain, *args[1:]], capture_output=True, timeout=10)


def extract(variant):
    path = source / variant / f"LightTTS-{variant}-arm64-{sha[:12]}.zip"
    assert (
        hashlib.sha256(path.read_bytes()).hexdigest()
        == (path.parent / "SHA256SUMS").read_text().split()[0]
    )
    app = work / variant / "LightTTS.app"
    assert not app.exists()
    subprocess.run(["ditto", "-x", "-k", path, app.parent], check=True, timeout=30)
    subprocess.run(["codesign", "--verify", "--deep", "--strict", app], check=True, timeout=20)
    return app / "Contents/MacOS/LightTTS"


standard = extract("Standard")
diagnostics = extract("Diagnostics")


def exercise(executable, *, audio=False, crash=False, paused=False):
    marker = work / "candidate-ready"
    marker.unlink(missing_ok=True)
    env = dict(os.environ, LIGHTTTS_LAUNCH_MARKER=str(marker))
    args = [
        executable,
        "-soundEffects",
        "Off",
        "-recordingSound",
        "None",
        "-autoPaste",
        "NO",
        "-inputDeviceUID",
        canary,
        "-selectedModel",
        "whisper-tiny.en",
    ]
    assert "LIGHTTTS_TRACE" not in env and "LIGHTTTS_TEST_TRACE" not in env
    if paused:
        args += ["-localTraceStopped", "YES"]
    if audio:
        defaults("delete", "testRecordingState")
        assert defaults("read", "testRecordingState").returncode != 0
        env.update(
            LIGHTTTS_TEST_AUDIO=str(work / "candidate.wav"),
            LIGHTTTS_TEST_AUTOSTART="1",
            LIGHTTTS_TEST_AUTOSTOP_SECONDS="6",
            LIGHTTTS_TEST_MODEL="whisper-tiny.en",
        )
    else:
        args.append("--ui-fixture")
    app = subprocess.Popen(args, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        require(
            lambda: marker.exists() and marker.read_bytes() == b"ready", 25, "catalog readiness missing"
        )
        if audio:
            require(
                lambda: defaults("read", "testRecordingState").stdout.strip() == b"done",
                50,
                "missing actual fixture transcription completion",
            )
        assert app.poll() is None
        if crash:
            require(
                lambda: journal.is_file() and b'"launch"' in journal.read_bytes(),
                8,
                "missing launch record before induced abrupt exit",
            )
            app.kill()
            assert app.wait(timeout=10) == -signal.SIGKILL
        else:
            subprocess.run([work / "quit", str(app.pid)], check=True, timeout=10)
            assert app.wait(timeout=15) == 0
    finally:
        if app.poll() is None:
            app.kill()
            app.wait(timeout=10)


exercise(standard, audio=True)
assert not directory.exists()
print("PASS extracted Standard app performed file transcription with no persistent journal", flush=True)
exercise(diagnostics, crash=True)
exercise(diagnostics, audio=True)
data = journal.read_bytes()
assert canary.encode() not in data and b"/Users/" not in data and b"candidate.wav" not in data
rows = list(map(json.loads, data.splitlines()))
sessions = set(row["session"] for row in rows)
assert len(sessions) == 2
session = [row for row in rows if row["session"] == rows[-1]["session"]]
names = [r["event"] for r in session]
assert names[-1] == "shutdown", "clean shutdown not observed"
for name in (
    "previousExitUnknown",
    "launch",
    "modelCatalogReady",
    "helperSpawned",
    "helperExited",
    "helperWarmUS",
    "quitApproved",
):
    assert name in names, "missing required process observation " + name
(start,) = [r for r in session if r["event"] == "start"]
take = [r for r in session if r["take"] == start["take"]]
for name in (
    "phaseStarting",
    "fileInput",
    "captureLive",
    "stop",
    "draining",
    "drainedFrames",
    "preprocessingStarted",
    "inference",
    "helperReadUS",
    "helperInferenceUS",
    "reply",
    "phaseDone",
):
    assert [r for r in take if r["event"] == name], "missing required take observation " + name
assert all(r["info"]["revision"] == int(sha[:12], 16) for r in rows)
assert not any(
    r["event"]
    in (
        "routeVerified",
        "pasteObserved",
        "writeFailed",
        "lostEvents",
        "helperTimingMissing",
        "helperWaitFailed",
    )
    for r in rows
)
samples = [r["usage"] for r in rows if "usage" in r]
assert any(
    len(s["processes"]) == 2
    and s["omitted"] == 0
    and all(
        p["counters"]["footprint"] > 0 and p["counters"]["cpuUS"] > 0
        for p in s["processes"]
        if "counters" in p
    )
    and all("counters" in p for p in s["processes"])
    for s in samples
)
print(
    "PASS extracted Diagnostics app recovered an abrupt exit and logged a timed file take, child reap and shutdown",
    flush=True,
)
exercise(diagnostics, paused=True)
exercise(standard)
assert journal.read_bytes() == data
print(
    "PASS stopped Diagnostics and a switch back to Standard left the previous private journal unchanged",
    flush=True,
)
