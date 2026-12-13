"""Prepare live capture observations without opening an audio device."""

import os
from pathlib import Path
import shutil


def install(root):
    app = root / "Sources/LightTTS"
    assert app.resolve() != Path("Sources/LightTTS").resolve()
    shutil.copy("Tests/Hosted/InputCost.swift", app)

    def replace(file, before, after):
        path = app / file
        code = path.read_text()
        assert code.count(before) == 1, f"stale fixture for {path.name}"
        path.write_text(code.replace(before, after))

    replace(
        "Platform/macOS/Capture/HALInput.swift",
        "        var description = AudioComponentDescription(",
        '        preconditionFailure("not the direct client")\n        var description = AudioComponentDescription(',
    )
    replace(
        "LightTTSApp.swift",
        "delegate?.catalogDidLoad()",
        """delegate?.catalogDidLoad()
            if let controller { Task { @MainActor in await InputCost.run(controller) } }""",
    )
    replace(
        "AppController.swift",
        "await AVCaptureDevice.requestAccess(for: .audio)",
        "AVCaptureDevice.authorizationStatus(for: .audio) == .authorized",
    )
    replace(
        "AudioCapture.swift",
        "let result = samples",
        "InputCost.event(5, samples.count); let result = samples",
    )
    if (app / "Platform/macOS/Capture/HALInput.swift").exists():
        replace(
            "AudioCapture.swift",
            "try unit.start()",
            "try unit.start(); InputCost.checkDevice(unit.device)",
        )
    else:
        replace(
            "AudioCapture.swift",
            "try engine.start()",
            "try engine.start(); InputCost.verify(engine.inputNode.audioUnit)",
        )
    if os.getenv("LAB_SUSTAINED") == "yes":
        native = (app / "Platform/macOS/Capture/HALInput.swift").exists()
        if native:
            replace(
                "AudioCapture.swift",
                "let result = samples.take()",
                "let result = samples.take(); result.withSamples(InputCost.proof)",
            )
        else:
            replace(
                "AudioCapture.swift",
                "let result = samples; lock.unlock()",
                "let result = samples; lock.unlock(); result.withUnsafeBufferPointer(InputCost.proof)",
            )
    if os.getenv("SOURCE_AUDIT") == "1":
        assert native
        monitor_packets(app, replace)
        replace(
            "AudioCapture.swift",
            "result.withSamples(InputCost.proof)",
            "result.withSamples(InputCost.proof);source?.verify(result)",
        )


def monitor_packets(app, replace):
    shutil.copy("Tests/Hosted/SourceCheck.swift", app)
    hal = "Platform/macOS/Capture/HALInput.swift"
    replace(hal, "if preferDirect, let direct", 'if preferDirect, getenv("TEST_UNIT")==nil, let direct')
    replace(hal, "private let planes: UnsafePointer", "fileprivate let planes: UnsafePointer")
    replace(
        hal,
        "    private(set) var clock =",
        "    let audit=SourceCheck()\n    private(set) var clock =",
    )
    replace(
        hal,
        "            let stamp = time.pointee",
        """            let stamp = time.pointee
            audit.observe(block.planes[0]+Int(block.length-frames),frames,stamp)""",
    )
    replace(
        hal,
        "        let status = render.packets.close()",
        "        let status = render.packets.close(); precondition(status != .timedOut)",
    )
    replace(
        hal,
        "    func seal() -> Bool",
        """    func verify(_ audio:PCM16k){
        let direct:Bool
        if case .device = source {direct=true} else {direct=false}
        precondition(format.channelCount==1 && format.sampleRate==16000)
        precondition(timingGap == render.clock.longest)
        render.audit.compare(audio,direct:direct,gap:render.clock.longest.rawValue)
    }
    func seal() -> Bool""",
    )
