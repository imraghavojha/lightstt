"""Exercise real Settings windows only in a disposable hosted macOS guest."""

import os
import re
import shutil
import subprocess
import sys
from pathlib import Path


def install(root):
    sources = (root / "Sources" / "LightTTS").resolve()
    assert sources != Path("Sources/LightTTS").resolve()
    boot = sources / "LightTTSApp.swift"
    text = boot.read_text()
    tag = "delegate?.catalogDidLoad()"
    assert text.count(tag) == 1
    boot.write_text(
        text.replace(
            tag,
            tag
            + """
            if let controller {
                Task { @MainActor in await SettingsLifetime.run(controller, menu) }
            }""",
        )
    )
    shutil.copy("Tests/Hosted/SettingsLifetime.swift", sources)


def observe(binary):
    assert os.getenv("RUNNER_ENVIRONMENT") == "github-hosted" and os.getenv("GITHUB_ACTIONS") == "true"
    assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
    for appearance in ("--light-appearance", "--dark-appearance"):
        cmd = [
            binary,
            "--ui-fixture",
            appearance,
            "-soundEffects",
            "Off",
            "-recordingSound",
            "None",
            "-increaseMicVolume",
            "NO",
        ]
        result = subprocess.run(
            cmd, capture_output=True, timeout=90, env=dict(os.environ, LIGHTTTS_TEST_MODEL="uninstalled")
        )
        receipts = []
        for line in result.stdout.splitlines():
            if re.fullmatch(rb"LAB settings\.state \[[0-9, ]+\]", line):
                print(line.decode(), flush=True)
            if re.fullmatch(rb"LAB settings\.(fault|result) \[[0-9, ]+\]", line):
                print(line.decode(), flush=True)
                receipts.append(line)
        assert result.returncode == 0, result.returncode
        assert receipts == [b"LAB settings.result [20, 80, 10, 2, 6, 20, 20]"]


if __name__ == "__main__":
    assert __debug__
    if sys.argv[1] == "--observe":
        observe(sys.argv[2])
    else:
        install(Path(sys.argv[1]))
