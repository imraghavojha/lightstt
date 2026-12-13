#!/usr/bin/env python3
"""Prepare audio and delivery observers in a scratch tree. Do not run native code here."""

from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile
from unittest.mock import patch

from clipboard import steps
from lab import calibration
from lab.measurements import require_completion
from virtual import instrument

BASE = "6090f82c45e584e778ac696627fb43e2e1238eeb"
FLAGS = (
    "LEVELS",
    "RATE",
    "PROFILE",
    "DUAL",
    "RAW_AUDIT",
    "SOURCE_AUDIT",
    "LAB_SUSTAINED",
    "LAB_VISIBLE",
)


def parse(root, *flags):
    sources = list((root / "Sources/LightTTS").rglob("*.swift"))
    assert len(sources) > 25
    subprocess.run(["swiftc", "-frontend", "-parse", *flags, *sources], check=True, timeout=30)


def prepare(root, kind, options):
    flags = {name: "0" for name in FLAGS}
    flags.update({name: "yes" if name == "LAB_SUSTAINED" else "1" for name in options})
    with patch.dict(os.environ, flags):
        kind.install(root)
    app = root / "Sources/LightTTS"
    controller = (app / "AppController.swift").read_text()
    assert "await AVCaptureDevice.requestAccess" not in controller
    assert "AVCaptureDevice.authorizationStatus(for: .audio) == .authorized" in controller
    if "LEVELS" in options:
        guarded = (app / "Platform/macOS/Audio/SystemVolume.swift").read_text()
        assert (
            guarded.count('uid == "org.lighttts.ci.signal.4" && InputDevice.systemDefault?.id != uid')
            == 1
        )
    parse(root)


def check_delivery_paths():
    for name in ("main", "verification", "previous", "candidate", "twin"):
        for visible in (False, True):
            expected = "delivery-finished" if visible else "clipboard-verified"
            if name in ("main", "verification"):
                expected = "legacy-finished"
            require_completion(["stop-enter", expected], name, visible)
            wrong = {"delivery-finished", "clipboard-verified", "legacy-finished"} - {expected}
            for invalid in ([], ["text-inserted"], [expected, expected], *[[x] for x in wrong]):
                try:
                    require_completion(invalid, name, visible)
                except AssertionError as error:
                    assert str(error) == "missing, duplicate or wrong delivery path"
                else:
                    raise AssertionError("incorrect delivery stage counted")
    print("PASS rejected 50 mismatched, absent, ambiguous or duplicate delivery markers")


def check_calibration():
    rows = [[n, n, (n + 1000) // 40, 0, 0, 0, 0] for n in calibration.TARGETS]
    calibration.check(rows, 40)
    assert "no evidence" in calibration.describe(rows, 40)
    alterations = [
        (rows[:8], 40),
        (rows[::-1], 40),
        (rows[:-1] + [[100_000_000, 100_000_000, 0, 0, 0, 0, 0]], 40),
        ([([*r[:2], 25, *r[3:]] if r[0] == 10_000 else r) for r in rows], 40),
        ([[*r[:4], -1, *r[5:]] for r in rows], 40),
        (rows, 1),
        (rows, float("nan")),
        (rows, True),
    ]
    for records, unit in alterations:
        try:
            calibration.check(records, unit)
        except ValueError:
            continue
        raise AssertionError("invalid calibration accepted")
    print(f"PASS rejected {len(alterations)} invalid CPU controls")


def check_board_probes(data):
    target = data / "ClipboardSession.swift"
    for mode, control in (("--repeat", "before-preparation"), ("--stages", "before-pool")):
        assert steps.source("0", mode) == Path(f"Tests/Controls/ClipboardSession.{control}.txt").read_text()
        for arm in ("0", "1"):
            prepared = subprocess.check_output(
                [sys.executable, "scripts/clipboard/steps.py", arm, mode], text=True, timeout=30
            )
            assert prepared.count("BoardCost.restore = BoardCost.sample()") == 1
            assert prepared.count("BoardCost.restore += BoardCost.sample()") == 1
            assert prepared.count("BoardCost.stage(") == (10 if mode == "--stages" else 0)
            target.write_text(prepared)
            subprocess.run(
                ["swiftc", "-frontend", "-parse", target, "scripts/clipboard/BoardCost.swift"],
                check=True,
                timeout=30,
            )
    for broken in ("", "private func restore() {}\n" * 2):
        try:
            steps.instrument(broken, False)
        except ValueError as error:
            assert "expected one clipboard restore method" in str(error)
        else:
            raise AssertionError("missing or ambiguous restore instrumentation accepted")
    print("PASS clipboard heap and stage probes on both frozen controls and current source")


def check():
    check_calibration()
    assert __debug__
    check_delivery_paths()
    with tempfile.TemporaryDirectory() as tmp:
        data = Path(tmp)
        prior = data / "prior" / "Sources"
        prior.mkdir(parents=True)
        subprocess.run(
            ["git", "archive", "--format=tar", "-o", data / "base.tar", BASE, "Sources"], check=True
        )
        subprocess.run(["tar", "-xf", data / "base.tar", "-C", prior.parent], check=True)
        version = 0

        def copy(sources):
            nonlocal version
            version += 1
            root = data / str(version)
            shutil.copytree(sources, root / "Sources")
            return root

        board = data / "board"
        board.mkdir()
        subprocess.run(
            [sys.executable, "scripts/hosted/prepare_clipboard.py", board], check=True, timeout=30
        )
        prepared = (board / "ClipboardSession.swift").read_text()
        assert "board.pasteboardItems" not in prepared and prepared.count("ClipboardRace.items") == 2
        subprocess.run(
            [
                "swiftc",
                "-frontend",
                "-parse",
                *board.rglob("*.swift"),
                "Tests/Hosted/ClipboardRace.swift",
            ],
            check=True,
            timeout=30,
        )
        print("PASS prepared the clipboard marker, read and replacement faults")

        rollback = data / "rollback"
        rollback.mkdir()
        subprocess.run(
            [sys.executable, "scripts/clipboard/interrupt.py", rollback], check=True, timeout=30
        )
        source = rollback / "ClipboardSession.swift"
        assert all(
            source.read_text().count("RestoreFault." + key + "(") == 1
            for key in ("write", "stage", "read", "published")
        )
        subprocess.run(
            ["swiftc", "-frontend", "-parse", source, "scripts/clipboard/RestoreFault.swift"],
            check=True,
            timeout=30,
        )
        check_board_probes(data)
        observer = data / "FocusTarget.swift"
        subprocess.run(
            [sys.executable, "scripts/editors/instrument.py", observer], check=True, timeout=30
        )
        for mode, key in [("role", "kAXRoleAttribute"), ("element", "kAXFocusedUIElementAttribute")]:
            for src in [observer, "Sources/LightTTS/FocusTarget.swift"]:
                fault = data / "Fault.swift"
                subprocess.run(
                    [sys.executable, "scripts/editors/fault.py", src, fault, mode],
                    check=True,
                    timeout=30,
                )
                assert fault.read_text().count("if key == " + key + ", Thread.current.") == 1
                subprocess.run(
                    ["swiftc", "-frontend", "-parse", fault, "scripts/editors/Publisher.swift"],
                    check=True,
                    timeout=30,
                )
        print(
            "PASS prepared rich clipboard rollback faults and missing AX fields with and without timing observers"
        )

        latest = Path("Sources")
        for options in [[], ["PROFILE"], ["PROFILE", "RATE"], ["LEVELS"], ["DUAL"], ["RAW_AUDIT"]]:
            prepare(copy(latest), instrument, options)
        # Original main is immutable. The one historical patch must apply to those
        # exact sources. Current observers are typed and compiled in the Mac jobs.
        root = copy(prior)
        subprocess.run(
            [
                "git",
                "apply",
                "--no-index",
                "--unidiff-zero",
                Path("Tests/Controls/input-main.patch").resolve(),
            ],
            check=True,
            cwd=root,
            timeout=30,
        )
        shutil.copy("Tests/Hosted/InputCost.swift", root / "Sources/LightTTS")
        assert (
            "await AVCaptureDevice.requestAccess"
            not in (root / "Sources/LightTTS/AppController.swift").read_text()
        )
        parse(root)
        for live, audit in [(True, False), (True, True), (False, True)]:
            root = copy(latest)
            flags = []
            if live:
                shutil.copy("Tests/Hosted/InputCost.swift", root / "Sources/LightTTS")
                flags.append("-DLIGHTTTS_LIVE")
            if audit:
                shutil.copy("Tests/Hosted/SourceCheck.swift", root / "Sources/LightTTS")
                flags.append("-DLIGHTTTS_SOURCE_AUDIT")
            parse(root, *flags)
        root = copy(latest)
        for source in ["InteractionExercise.swift", "DeliveryStall.swift"]:
            shutil.copy(Path("Tests/Hosted") / source, root / "Sources/LightTTS")
        parse(root, "-DLIGHTTTS_EXERCISE")
        subprocess.run(
            [
                "swiftc",
                "-frontend",
                "-parse",
                "-DLIGHTTTS_EXERCISE",
                root / "Sources/LightTTSEngine/Helper.swift",
                "Tests/Hosted/HelperFault.swift",
            ],
            check=True,
            timeout=30,
        )

        routes = copy(latest)
        subprocess.run([sys.executable, "scripts/hosted/routes.py", routes], check=True, timeout=30)
        parse(routes)
        observer = data / "census"
        root = observer / "source"
        version += 1
        shutil.copytree(latest, root / "Sources")
        subprocess.run(
            [sys.executable, "scripts/lab/hal_growth.py", observer, "patch"], check=True, timeout=30
        )
        shutil.copy("scripts/lab/hal_growth.swift", root / "Sources/LightTTS/HALGrowth.swift")
        parse(root)
        for scratch in [routes, root]:
            app = scratch / "Sources/LightTTS"
            assert "await AVCaptureDevice.requestAccess" not in (app / "AppController.swift").read_text()
            monitor = (app / "Platform/macOS/Capture/RouteMonitor.swift").read_text()
            assert "LTHALObservation(" in monitor

        for signals in ("0", "1"):
            picker = copy(latest)
            subprocess.run(
                [sys.executable, "scripts/picker/control.py", picker],
                env=dict(os.environ, PICKER_SIGNALS=signals),
                check=True,
                timeout=30,
            )
            code = picker / "Sources/LightTTS"
            assert (
                "await AVCaptureDevice.requestAccess" not in (code / "AppController.swift").read_text()
            )
            observed = "SignalWitness.shared.opened(unit)" in (code / "AudioCapture.swift").read_text()
            assert observed == (signals == "1") == (code / "SignalWitness.swift").exists()
            assert observed == (code / "Signature.swift").exists()
            parse(picker)

        # The rendering, simultaneous key and stalled-drain probes have
        # their own source anchors in addition to the normal capture probes.
        for script in [
            "hosted/spaces.py",
            "hosted/capture-stress.py",
            "lab/profile-blocks.py",
            "lab/observe.py",
        ]:
            root = copy(latest)
            flags = []
            if script == "lab/profile-blocks.py":
                shutil.copy("Tests/Hosted/InputCost.swift", root / "Sources/LightTTS")
                flags.append("-DLIGHTTTS_LIVE")
            subprocess.run(
                [sys.executable, Path("scripts") / script, root],
                env=dict(os.environ, LAB_VISIBLE="0"),
                check=True,
                timeout=30,
            )
            parse(root, *flags)
        root = copy(latest)
        subprocess.run([sys.executable, "scripts/settings/control.py", root], check=True, timeout=30)
        parse(root)
        for sources, marker in ((prior, "legacy-finished"), (latest, "clipboard-verified")):
            root = copy(sources)
            subprocess.run([sys.executable, "scripts/measure/observe.py", root], check=True, timeout=30)
            text = (root / "Sources/LightTTS/AppController.swift").read_text()
            assert '"text-inserted"' not in text and text.count(f'"{marker}"') == 1
            assert ('"delivery-finished"' in text) == (sources == latest)
            parse(root)
        print(f"PASS prepared and syntax-checked {version} disposable builds without running them")

        # Nonzero exits for another reason, such as a missing compiler,
        # must never count as finding this regression.
        broken = copy(latest)
        volume = broken / "Sources/LightTTS/Platform/macOS/Audio/SystemVolume.swift"
        original = volume.read_text()
        tag = "guard attached else { return false }"
        assert original.count(tag) == 1
        volume.write_text(original.replace(tag, "guard attached else { return }"))
        with patch.dict(os.environ, {k: "1" if k == "LEVELS" else "0" for k in FLAGS}):
            try:
                instrument.install(broken)
            except AssertionError as fault:
                assert str(fault) == "stale fixture for SystemVolume.swift"
            else:
                raise AssertionError("obsolete virtual volume guard escaped detection")
        print("PASS rejected a stale virtual input write guard")


if __name__ == "__main__":
    check()
