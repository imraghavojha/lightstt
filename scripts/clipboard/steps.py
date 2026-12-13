"""Insert aggregate process counters at the ownership boundaries of a private fixture."""

from pathlib import Path
import sys

path = Path(sys.argv[1]).resolve()
assert not path.is_relative_to(Path("Sources").resolve()) and path.name == "ClipboardSession.swift"
source = path.read_text()
for code, label in enumerate(
    [
        "guard let items = board.pasteboardItems",
        "let original: [Snapshot.Item]",
        "guard let prepared = Snapshot.prepare(",
        "return Capture(count: count, original: Snapshot",
        "let cleared = board.clearContents()",
        "Diagnostics.shared.record(.clipboardVerified)",
        "var revision = expected",
        "if items.isEmpty || board.writeObjects(items)",
        "if verified(snapshot, at: revision)",
        "restored = (expected, revision)",
    ]
):
    assert source.count(label) == 1
    source = source.replace(label, f"BoardCost.stage({code}); " + label)
path.write_text(source)
