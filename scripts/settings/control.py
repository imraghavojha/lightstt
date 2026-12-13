"""Exercise real Settings windows only in a disposable hosted macOS guest."""

import os
import re
import shutil
import subprocess
import sys
import tempfile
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


def run(cmd):
    observed = []
    result = subprocess.Popen(
        cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        env=dict(os.environ, LIGHTTTS_TEST_MODEL="uninstalled"),
    )
    try:
        stdout, _ = result.communicate(timeout=90)
    except subprocess.TimeoutExpired as exc:
        try:
            with tempfile.TemporaryDirectory() as work:
                report = Path(work) / "sample"
                stack = subprocess.run(
                    ["sample", str(result.pid), "1", "-file", str(report)],
                    capture_output=True,
                    timeout=10,
                )
                if stack.returncode == 0:
                    symbols = [
                        "mach_msg",
                        "AppKit",
                        "NSWindow",
                        "runModal",
                        "NSEvent",
                        "performClose",
                        "NSAlert",
                        "NSApplication run",
                        "windowDid",
                        "SettingsWindowPresenter",
                        "SettingsLifetime",
                        "SettingsView",
                        "dispatch_sync",
                        "AppController",
                        "SwiftUI",
                        "NSPanel",
                        "miniaturize",
                        "NSPasteboard",
                        "__ulock_wait",
                        "NSOpenPanel",
                        "terminate:",
                        "NSWorkspace",
                        "_NSRunLoop",
                        "AppDelegate",
                    ]
                    content = report.read_text(errors="replace")
                    print("LAB settings.stacks", [content.count(s) for s in symbols], flush=True)
        finally:
            result.kill()
            result.wait()
        stdout = exc.stdout or b""
    for line in stdout.splitlines():
        if re.fullmatch(rb"LAB settings\.(state|fault|result|vanilla|owners|active) \[[0-9, ]+\]", line):
            observed.append(line)
    for line in observed:
        if result.returncode or b".state " not in line:
            print(line.decode(), flush=True)
    return result.returncode, observed


def observe(binary, control):
    assert (
        os.getenv("RUNNER_ENVIRONMENT") == "github-hosted" and os.getenv("GITHUB_ACTIONS") == "true"
    )
    assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
    code, vanilla = run([control])
    assert code == 0 and len(vanilla) == 4
    failures = []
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
        args = sys.argv[4:]
        if os.getenv("REENTER") == "1":
            code, rows = run(cmd + args + ["--reenter"])
            if code or len(rows) != 1 or not rows[0].startswith(b"LAB settings.active [64, "):
                failures.append(code)
            continue
        if os.getenv("FOLLOW") == "1":
            args += ["--after"]
            if appearance == "--dark-appearance":
                args += ["--panel"]
            args += ["--event", "--hide"]
        code, rows = run(cmd + args)
        receipts = [x for x in rows if b".state " not in x and b".owners " not in x]
        if code or receipts != [b"LAB settings.result [20, 80, 10, 2, 6, 20, 20]"]:
            failures.append(code)
    assert not failures, failures


if __name__ == "__main__":
    assert __debug__
    if sys.argv[1] == "--observe":
        observe(sys.argv[2], sys.argv[3])
    else:
        install(Path(sys.argv[1]))
