"""Run the actual application with a test observer. Preserve AUHAL input and converted data."""

import os, re, shutil, subprocess, sys
from pathlib import Path

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
levels = os.getenv("LEVELS") == "1"
rate = os.getenv("RATE") == "1"
profile = os.getenv("PROFILE") == "1"
if len(sys.argv) == 2:
    app = Path(sys.argv[1]) / "Sources/LightTTS"
    for file in ["Exercise.swift", "Signature.swift"]:
        shutil.copy(Path("Tests/VirtualInput") / file, app)

    if levels:
        shutil.copy(Path("Tests/VirtualInput/Levels.swift"), app)
    if profile:
        shutil.copy(Path("Tests/VirtualInput/Profile.swift"), app)

    def patch(file, tag, new):
        p = app / file
        data = p.read_text()
        assert data.count(tag) == 1
        p.write_text(data.replace(tag, new))

    if levels:
        patch(
            "Platform/macOS/Audio/SystemVolume.swift",
            "guard attached else { return false }",
            """precondition(scope == kAudioDevicePropertyScopeInput
            && uid == "org.lighttts.ci.signal.4" && InputDevice.systemDefault?.id != uid)
        guard attached else { return false }""",
        )
        with (app / "AppController.swift").open("a") as f:
            f.write("""\nextension AppController {
                func testRestoration() async { await audioDucking.waitForRestoration() }
            }\n""")
    if profile:
        patch(
            "Exercise.swift",
            "private var reported: AudioObjectID?",
            """private var bytes = Data()
    var captured:Data { lock.withLock { bytes } }
    private var reported: AudioObjectID?""",
        )
        patch(
            "Exercise.swift",
            "result = row + [gap ? 1 : 0]",
            """bytes = audio.withSamples { Data(buffer:$0) }
            result = row + [gap ? 1 : 0]""",
        )

    tag = "delegate?.catalogDidLoad()"
    patch(
        "LightTTSApp.swift",
        tag,
        tag
        + """
            if let controller { Task { @MainActor in await SignalExercise.run(controller, menu: menu) } }""".replace(
            "SignalExercise", "Levels" if levels else "Profile" if profile else "SignalExercise"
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
            SignalWitness.shared.drained(result,source:source,frames:source.testFrames,gap:source.testGap)
        }""",
    )
    if levels:
        patch(
            "AudioCapture.swift", "SignalWitness.shared.opened(unit)", "LevelWitness.shared.opened(unit)"
        )
        patch(
            "AudioCapture.swift",
            "SignalWitness.shared.drained(result,",
            "LevelWitness.shared.drained(result,",
        )
    if profile:
        patch("AudioCapture.swift", "if let source, !interrupted {", "if let source {")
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
    if rate:
        assert profile
        with (app / "Profile.swift").open("a") as target:
            target.write("\n" + Path("Tests/VirtualInput/Rate.swift").read_text())
        patch(
            "Profile.swift",
            "        InputSelection.current = key\n        func inventory",
            """        InputSelection.current = key
        if env["RATE"] == "1" { await rateTest(app); return }
        func inventory""",
        )
        # Reproduce an in-flight property change: delivery to RouteMonitor
        # has not yet happened when the user's Stop seals a take.
        patch(
            "Platform/macOS/Capture/RouteMonitor.swift",
            "listener = { _, _ in changed() }",
            "listener = { _, _ in }",
        )
        patch(
            "Platform/macOS/Capture/NativeCaptureBridge.swift",
            "import Combine",
            "import Combine\nimport Foundation",
        )
        patch(
            "Platform/macOS/Capture/NativeCaptureBridge.swift",
            "NativeCaptureDriver(preferDirect: true)",
            'NativeCaptureDriver(preferDirect: ProcessInfo.processInfo.environment["RATE_MODE"] == "direct")',
        )
        patch(
            hal,
            "    var healthy: Bool {",
            """    var isDirectTest: Bool {
        if case .device = source { return true }
        return false
    }
    var healthy: Bool {""",
        )
        patch(
            "Exercise.swift",
            "let device = source.device",
            """let device = source.device
        precondition(source.isDirectTest == (ProcessInfo.processInfo.environment["RATE_MODE"] == "direct"))""",
        )
    if os.getenv("RAW_AUDIT") == "1":
        shutil.copy("Tests/VirtualInput/RawAudit.swift", app)
        patch(hal, "private let planes: UnsafePointer", "fileprivate let planes: UnsafePointer")
        patch(hal, "private let channels: Int", "fileprivate let channels: Int")
        patch(
            hal,
            "private(set) var testFrames = 0",
            "let audit = RawAudit()\n    private(set) var testFrames = 0",
        )
        patch(
            hal,
            "            testFrames += Int(frames)",
            """            audit.append(
                block.planes, offset: block.length - frames, channels: block.channels,
                frames: frames, stamp: stamp)
            testFrames += Int(frames)""",
        )
        patch(
            hal,
            "    var testGap:Bool",
            """    func verifySignal(_ index:Int, _ audio:PCM16k) {
        render.audit.check(index:index,format:format,clock:render.clock,audio:audio)
    }
    var testGap:Bool""",
        )
        patch(
            "Exercise.swift",
            "        let row = audio.withSamples",
            """        source.verifySignal(index, audio)
        let row = audio.withSamples""",
        )
    if os.getenv("DUAL") == "1":
        patch(
            hal,
            "    var healthy: Bool {",
            """    var direct: Bool {
        if case .device = source { return true }
        return false
    }
    var healthy: Bool {""",
        )
        patch(
            hal,
            "case .device(let client): try Self.require(client.start())",
            """case .device(let client):
                if ProcessInfo.processInfo.environment["INJECT"] == "failure" {
                    print("LAB signals.refused [1]")
                    fflush(stdout)
                    throw Self.unavailable
                }
                try Self.require(client.start())""",
        )
        patch(
            hal,
            "if preferDirect, let direct =",
            """if preferDirect, ProcessInfo.processInfo.environment["INJECT"] != "format", let direct =""",
        )
        patch(
            "Exercise.swift",
            "let device = source.device",
            """let device = source.device
        precondition(source.direct == (ProcessInfo.processInfo.environment["INJECT"] == "direct"))""",
        )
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
    assert rows.count(b"LAB signals.silent [18]") == 1
    sys.exit(0)
if os.getenv("RAW_AUDIT") == "1":
    import json

    audit = [
        json.loads(line.split(maxsplit=2)[2]) for line in rows if line.startswith(b"LAB signals.raw ")
    ]
    assert len(audit) == 40 and all(len(row) == 11 and row[-2:] == [1, 1] for row in audit)
    rows = [line for line in rows if not line.startswith(b"LAB signals.raw ")]
    takes = [
        json.loads(line.split(maxsplit=2)[2]) for line in rows if line.startswith(b"LAB signals.take ")
    ]
    assert len(takes) == 40 and all(a[0] == t[5] and a[2] == t[6] for a, t in zip(audit, takes))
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
