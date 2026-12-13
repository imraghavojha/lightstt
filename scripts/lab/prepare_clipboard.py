"""Force failed lookups and publication races only in a scratch copy."""

from pathlib import Path
import shutil
import sys


def prepare(out):
    runtime = out / "LightTTSRuntime"
    shutil.copytree("Sources/LightTTSRuntime", runtime)
    item = runtime / "Insertion/TranscriptPasteboardItem.swift"
    code = item.read_text()
    assert code.count("item.setString(") == 1 and code.count("item.setData(") == 2
    code = code.replace("item.setString(", "probeString(item, ")
    code = code.replace("item.setData(", "probeData(item, text, ")
    item.write_text(
        code
        + """
private func probeString(_ item: NSPasteboardItem, _ text:String, forType type:NSPasteboard.PasteboardType) -> Bool {
    text != "fixture-no-string" && item.setString(text, forType:type)
}
private func probeData(_ item: NSPasteboardItem, _ text:String, _ data:Data, forType type:NSPasteboard.PasteboardType) -> Bool {
    guard text != "fixture-no-" + type.rawValue else { return false }
    return item.setData(data, forType:type)
}
"""
    )
    src = Path("Sources/LightTTS/Platform/macOS/Insertion/ClipboardSession.swift")
    code = src.read_text()
    anchor = "let count = board.changeCount\n        guard count == cleared, let actual"
    assert code.count(anchor) == 1
    read = "let actual = board.string(forType: .string)"
    assert code.count(read) == 1
    code = code.replace(read, "let actual = ClipboardRace.read(board)")
    assert code.count("board.pasteboardItems") == 2
    code = code.replace("board.pasteboardItems", "ClipboardRace.items(board)")
    (out / src.name).write_text(
        code.replace(anchor, "ClipboardRace.interrupt(board)\n        " + anchor)
    )


if __name__ == "__main__":
    prepare(Path(sys.argv[1]))
