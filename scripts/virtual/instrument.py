"""Prepare virtual-input source overlays in disposable build trees. No HAL access."""

import os
from pathlib import Path
import shutil


def observe_signal(patch):
    """Read driver identity and the frame count actually accepted by the render callback."""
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


def install(root):
    app = root / "Sources/LightTTS"
    assert app.resolve() != Path("Sources/LightTTS").resolve()
    levels = os.getenv("LEVELS") == "1"
    rate = os.getenv("RATE") == "1"
    profile = os.getenv("PROFILE") == "1"
    for file in ["Exercise.swift", "Signature.swift"]:
        shutil.copy(Path("Tests/VirtualInput") / file, app)

    if levels:
        shutil.copy(Path("Tests/VirtualInput/Levels.swift"), app)
    if profile:
        shutil.copy(Path("Tests/VirtualInput/Profile.swift"), app)

    def patch(file, tag, new):
        p = app / file
        data = p.read_text()
        assert data.count(tag) == 1, f"stale fixture for {p.name}"
        p.write_text(data.replace(tag, new))

    if levels:
        patch(
            "Platform/macOS/Audio/SystemVolume.swift",
            "guard attached else { return false }",
            """precondition(scope == kAudioDevicePropertyScopeInput
            && uid == "org.lighttts.ci.signal.4" && InputDevice.systemDefault?.id != uid)
        guard attached else { return false }""",
        )
        tag = "    func start(factor: Float?) -> Bool {"
        patch(
            "Platform/macOS/Audio/SystemVolume.swift",
            tag,
            "    var fixtureChannels: UInt32? { device.channelCount() }\n" + tag,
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
    observe_signal(patch)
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
        block = "Platform/macOS/Capture/InputBlock.swift"
        patch(block, "private let planes: UnsafePointer", "let planes: UnsafePointer")
        patch(block, "private let channels: Int", "let channels: Int")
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
        precondition(timingGap == render.clock.longest)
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
