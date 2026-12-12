"""Measure aggregate memory of the actual Settings and menu after closing and reopening."""

import json, os, re, selectors, subprocess, sys, wave
from pathlib import Path

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
if len(sys.argv) > 1:
    app = Path(sys.argv[1]) / "Sources/LightTTS"
    launch = app / "LightTTSApp.swift"
    s = launch.read_text()
    anchor = "delegate?.catalogDidLoad()"
    assert s.count(anchor) == 1
    launch.write_text(
        s.replace(anchor, anchor + "\n            Task { @MainActor in await menu.trial() }")
    )
    menu = app / "Views/MenuBar/MenuBarController.swift"
    menu.write_text(menu.read_text() + "\n" + Path("scripts/relief/Trial.swift").read_text())
    sys.exit(0)
from resources import sample, report, rounded

with wave.open("silent.wav", "wb") as track:
    track.setparams((1, 2, 16000, 0, "NONE", "not compressed"))
    track.writeframes(bytes(64000))
cases = ["normal", "drop", "both", "trim", "both", "trim", "normal", "drop"]
for run, mode in enumerate(cases + cases[::-1]):
    report("begin", [run, mode])
    with subprocess.Popen(
        [
            "./measure",
            "--ui-fixture",
            "-soundEffects",
            "Off",
            "-recordingSound",
            "None",
            "-increaseMicVolume",
            "NO",
            "-recordingWindow",
            "Mini",
        ],
        env=dict(
            os.environ,
            STRATEGY=mode,
            LIGHTTTS_TEST_AUDIO=str(Path("silent.wav").resolve()),
            LIGHTTTS_TEST_MODEL="uninstalled",
        ),
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        bufsize=0,
    ) as p:
        try:
            actions = []
            pauses = []
            stage = 0
            with selectors.DefaultSelector() as sel:
                sel.register(p.stdout, selectors.EVENT_READ)
                while stage < 40:
                    assert sel.select(15), "missing observation"
                    line = p.stdout.readline()
                    assert line, ("exit", p.poll(), stage)
                    if not re.fullmatch(rb"LAB (heap|trim|present) \[[0-9, ]+\]\n", line):
                        continue
                    _, key, fields = line.split(b" ", 2)
                    row = json.loads(fields)
                    if key == b"heap":
                        assert row[0] == stage and len(row) >= 37 and row[1] > 0
                        report("after", [run, stage, rounded(sample(p.pid)), row[1:13]])
                        stage += 1
                    elif key == b"trim":
                        pauses.append(row)
                    elif key == b"present":
                        actions.append(row)
            assert len(pauses) == 13 and len(actions) == 48 and p.wait(timeout=10) == 0
            report("durations", [run, pauses, actions])
        finally:
            if p.poll() is None:
                p.kill()
