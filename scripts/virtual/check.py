"""Run the actual application with a test observer. Preserve AUHAL input and converted data."""

import os, re, shutil, subprocess, sys
from pathlib import Path

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
profile = os.getenv("PROFILE") == "1"
if len(sys.argv) == 2:
    app = Path(sys.argv[1]) / "Sources/LightTTS"
    for file in ["Exercise.swift", "Signature.swift"]:
        shutil.copy(Path("Tests/VirtualInput") / file, app)

    if profile:
        shutil.copy(Path("Tests/VirtualInput/Profile.swift"), app)

    def patch(file, tag, new):
        p = app / file
        data = p.read_text()
        assert data.count(tag) == 1
        p.write_text(data.replace(tag, new))

    tag = "delegate?.catalogDidLoad()"
    patch(
        "LightTTSApp.swift",
        tag,
        tag
        + """
            if let controller { Task { @MainActor in await SignalExercise.run(controller, menu: menu) } }""".replace(
            "SignalExercise", "Profile" if profile else "SignalExercise"
        ),
    )
    patch(
        "AppController.swift",
        "await AVCaptureDevice.requestAccess(for: .audio)",
        "AVCaptureDevice.authorizationStatus(for: .audio) == .authorized",
    )
    patch(
        "AppController.swift",
        "    var recordingPanelVisible: Bool",
        """    var observedDevice: UInt32? { input.route?.device }
    var observedSignal: InputHealth.Signal? { input.signal }
    var recordingPanelVisible: Bool""",
    )
    tag = "    private func microphoneItem() -> NSMenuItem {"
    patch(
        "Views/MenuBar/MenuBarController.swift",
        tag,
        "    func signalMenu() -> NSMenu { microphoneItem().submenu! }\n" + tag,
    )
    tag = "        try unit.start()"
    patch("AudioCapture.swift", tag, tag + "\n        SignalWitness.shared.opened(unit)")
    tag = "        let result = samples.take()"
    patch(
        "AudioCapture.swift",
        tag,
        tag
        + """
        if let source, !interrupted {
            SignalWitness.shared.drained(result,frames:source.testFrames,gap:source.testGap)
        }""",
    )
    hal = "Platform/macOS/Capture/HALInput.swift"
    patch(
        hal,
        "    var healthy: Bool {",
        """    var testFrames:Int { render.testFrames }
    var testGap:Bool { render.clock.advanced || render.clock.reversed }
    var healthy: Bool {""",
    )
    tag = "    private(set) var clock = InputClock()"
    patch(hal, tag, "    private(set) var testFrames = 0\n" + tag)
    tag = "            clock.observe("
    patch(hal, tag, "            testFrames += Int(frames)\n" + tag)
    sys.exit(0)

program = sys.argv[2]
result = subprocess.run(
    [
        program,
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
    env=dict(os.environ, VIRTUAL_RUNNER="yes", LIGHTTTS_TEST_MODEL="uninstalled"),
    capture_output=True,
    timeout=145,
)
rows = [
    line
    for line in result.stdout.splitlines()
    if re.fullmatch(rb"LAB signals\.[a-z]+ \[[0-9, \-]+\]", line)
]
for line in rows:
    print(line.decode())
if profile:
    assert result.returncode == 0 and rows[-1] == b"LAB signals.profile [6, 0]", result.returncode
    sys.exit(0)
assert result.returncode == 0 and len(rows) == 41 and rows[-1] == b"LAB signals.totals [40, 0]", (
    result.returncode
)
