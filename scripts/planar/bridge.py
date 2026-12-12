"""Patch a disposable current release only, preserving all capture checks."""

import sys
from pathlib import Path

root = Path(sys.argv[1]) / "Sources/LightTTS"
capture = root / "AudioCapture.swift"
data = capture.read_text()
before = "let result = samples.take()"
assert data.count(before) == 1
data = data.replace(
    before,
    before
    + """
        precondition(!interrupted && !result.isEmpty && result.withSamples { $0.allSatisfy { $0 == 0 } })""",
)
capture.write_text(data)
if sys.argv[2] == "main":
    raise SystemExit()
assert sys.argv[2] == "candidate"
code = Path("scripts/planar/PlanarStream.swift").read_text()
(root / "PlanarStream.swift").write_text(
    code.replace("samples: inout [Float]", "samples: inout CaptureStorage")
)
data = data.replace("var stream: MicrophoneStream?", "var stream: PlanarStream?").replace(
    "let stream = MicrophoneStream(unit.format)", "let stream = PlanarStream(unit.format)"
)
old = """source.drain { buffer in
            if let value = stream.receive(buffer, into: &samples)"""
assert data.count(old) == 1
capture.write_text(
    data.replace(
        old,
        """source.drain { planes,offset,length in
            if let value = stream.receive(planes,offset:offset,length:length,into:&samples)""",
    )
)
f = root / "Platform/macOS/Capture/HALInput.swift"
s = f.read_text()


def block(begin, end, replacement):
    global s
    assert s.count(begin) == 1
    a = s.index(begin)
    b = s.index(end, a + 1)
    s = s[:a] + replacement + s[b:]


block(
    "    // A converter can produce",
    "\n}\n\n/// Only the HAL",
    """    func consume(_ use: (UnsafePointer<UnsafeMutablePointer<Float>>,Int,UInt32)->Void) {
        var offset=0
        for index in 0..<count {
            let frames=lengths[index]
            use(planes,offset,frames)
            offset+=Int(frames)
        }
        precondition(offset==length)
        count=0
        length=0
    }""",
)
block("        guard let workspace", "        let capacity = slice", "")
s = s.replace("    private let scratch: AVAudioPCMBuffer\n", "")
s = s.replace(
    "func drain(_ consume: (AVAudioPCMBuffer) -> Void)",
    "func drain(_ consume: (UnsafePointer<UnsafeMutablePointer<Float>>,Int,UInt32)->Void)",
)
s = s.replace("$0.consume(into: scratch, consume)", "$0.consume(consume)")
assert "scratch" not in s and s.count("func drain(_ consume: (UnsafePointer") == 2
f.write_text(s)
