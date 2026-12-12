"""Compare actual application launches in the disposable VM, no global environment changes."""

import json
import os
from pathlib import Path
import plistlib
import subprocess
import sys
import time
import wave

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted" and os.environ["GITHUB_ACTIONS"] == "true"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
policies = [
    {},
    {"MallocSpaceEfficient": "1"},
    {"MallocNanoZone": "0"},
    {"MallocSpaceEfficient": "1", "MallocNanoZone": "1"},
    {"MallocMaxMagazines": "1"},
    {"MallocSpaceEfficient": "1", "MallocLargeCache": "1"},
    {"MallocMaxMagazines": "1", "MallocNanoZone": "0"},
    {},
]


def code(values):
    return (
        int("MallocSpaceEfficient" in values)
        + 2 * int("MallocNanoZone" in values)
        + 4 * int("MallocMaxMagazines" in values)
        + 8 * int("MallocLargeCache" in values)
        + 16 * int(values.get("MallocNanoZone") == "1")
    )


for flag in set().union(*policies):
    assert flag not in os.environ

if len(sys.argv) == 2:
    src = Path(sys.argv[1])
    app = src / "Sources/LightTTS"
    path = app / "LightTTSApp.swift"
    code = path.read_text()
    key = "@MainActor static func main() {"
    tag = "delegate?.catalogDidLoad()"
    assert code.count(key) == code.count(tag) == 1
    path.write_text(
        code.replace(key, key + "\n        LaunchFixture.setup()").replace(
            tag, tag + "\n            Task { @MainActor in await menu.launchExercise() }"
        )
    )
    menu = app / "Views/MenuBar/MenuBarController.swift"
    menu.write_text(menu.read_text() + "\n" + Path("scripts/launch/Launch.swift").read_text())
    for arm, policy in enumerate(policies):
        launch = {"LIGHTTTS_SENTINEL": "present", **policy}
        info = dict(
            CFBundleName="Probe",
            CFBundleExecutable="LightTTS",
            LSUIElement=True,
            CFBundleIdentifier="test.lighttts.launch.trial" + str(arm),
            CFBundlePackageType="APPL",
            CFBundleVersion="1",
            LSMinimumSystemVersion="14.2",
            LSEnvironment=launch,
        )
        (src / (str(arm) + ".plist")).write_bytes(plistlib.dumps(info))
    sys.exit()

from resources import sample, rounded, report

f = Path.cwd() / "scores"
with wave.open(str(f) + ".wav", "wb") as writer:
    writer.setparams((1, 2, 16000, 0, "NONE", "not compressed"))
    writer.writeframes(bytes(32000))
arms = [0, 1, 7, 2, 6, 3, 5, 4]
rotations = [[(a + offset) % 8 for a in arms] for offset in range(8)]
for i, arm in enumerate(sum(rotations, [])):
    f.write_bytes(b"")
    start = time.monotonic()
    proc = subprocess.Popen(
        [
            "open",
            "-n",
            "-g",
            "-W",
            str(Path.cwd() / f"Probe{arm}.app"),
            "--args",
            "--ui-fixture",
            "--result",
            str(f),
            "-soundEffects",
            "Off",
            "-recordingSound",
            "None",
            "-increaseMicVolume",
            "NO",
            "-recordingWindow",
            "Mini",
        ],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    pid = None
    with f.open() as inp:
        for phase in range(14):
            deadline = time.monotonic() + 12
            while True:
                row = inp.readline()
                if row:
                    break
                assert proc.poll() is None and time.monotonic() < deadline, ("launch", i, arm, phase)
                time.sleep(0.01)
            actual, flag, observed, number, duration, zone = json.loads(row)
            assert number == phase and actual > 1 and pid in (None, actual)
            pid = actual
            metrics = sample(pid)
            report(
                "launch." + str(arm),
                [
                    i,
                    phase,
                    flag,
                    observed,
                    round((time.monotonic() - start) * 1000, 3),
                    round(duration / 1e6, 4),
                    rounded(metrics),
                    zone,
                ],
            )
            assert flag == 1 and observed == code(policies[arm]), (
                "Launch Services environment differs",
                i,
                arm,
                flag,
                observed,
            )
    assert proc.wait(timeout=12) == 0
    assert subprocess.run(["ps", "-p", str(pid)], capture_output=True).returncode != 0
report("launch.total", [64, 384, 320])
