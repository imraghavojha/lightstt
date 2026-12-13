"""Add a raw pre-publication observer in a disposable build of the live speech job."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lab"))
from live_instrument import monitor_packets


def install(root):
    app = root / "Sources/LightTTS"
    assert app.resolve() != Path("Sources/LightTTS").resolve()

    def replace(file, before, after):
        path = app / file
        s = path.read_text()
        assert s.count(before) == 1, f"obsolete scratch monitor in {file}"
        path.write_text(s.replace(before, after))

    monitor_packets(app, replace)
    hal = "Platform/macOS/Capture/HALInput.swift"
    replace(hal, 'getenv("TEST_UNIT")==nil', "SourceCheck.chooseDirect()")
    replace(
        hal,
        "        let status = packets.append { block in",
        """        let began = mach_absolute_time()
        let status = packets.append { block in
            let jumps = audit.jumps
            defer { audit.consumed(began, before:jumps) }""",
    )
    replace(
        "AudioCapture.swift",
        "let result = samples.take()",
        "let result = samples.take();source?.verify(result)",
    )
    replace(
        "SourceCheck.swift",
        'print("LAB source", values)\n        fflush(stdout)',
        r'FileHandle.standardError.write(Data("\nPACKET \(values + timings)\n".utf8))',
    )


if __name__ == "__main__":
    install(Path(sys.argv[1]))
