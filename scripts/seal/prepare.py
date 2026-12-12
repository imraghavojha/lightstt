from pathlib import Path
import shutil, sys

app = Path(sys.argv[1]) / "Sources/LightTTS"
legacy = sys.argv[2] == "main"
for file in ["scripts/seal/Probe.swift", "Tests/VirtualInput/Signature.swift"]:
    shutil.copy(file, app)


def insert(file, tag, s):
    p = app / file
    data = p.read_text()
    assert data.count(tag) == 1, tag
    p.write_text(data.replace(tag, tag + "\n" + s))


insert(
    "LightTTSApp.swift",
    "delegate?.catalogDidLoad()",
    "            Task { @MainActor in await SealProbe.measure() }",
)
if legacy:
    insert(
        "AudioCapture.swift",
        "try engine.start()",
        "            SealProbe.readback(engine.inputNode.audioUnit, deviceUID!)",
    )
else:
    insert("AudioCapture.swift", "try unit.start()", "        SealProbe.observe(unit.device,deviceUID)")
    insert(
        "Platform/macOS/Capture/HALInput.swift",
        "if status != .timedOut {",
        "            SealProbe.clock(render.clock.advanced,render.clock.reversed)",
    )
