"""Simulate a stalled or failed restoration only in a scratch copy."""
from pathlib import Path
import sys


def install(folder):
    source = Path("Sources/LightTTS/Platform/macOS/Insertion/ClipboardSession.swift")
    output = folder / source.name
    assert output.resolve() != source.resolve()
    text = source.read_text()
    for marker, change in [
        ("item.setData(data, forType: type)", "RestoreFault.stage(data, on: item, for: type)"),
        ("board.writeObjects(items)", "RestoreFault.write(items, board)"),
        ("let written = board.pasteboardItems", "let written = RestoreFault.read(board)"),
        ("let actual = board.string(forType: .string)", "let actual = RestoreFault.published(board)"),
    ]:
        assert text.count(marker) == 1, "obsolete restore hook"
        text = text.replace(marker, change)
    output.write_text(text)


if __name__ == "__main__":
    install(Path(sys.argv[1]))
