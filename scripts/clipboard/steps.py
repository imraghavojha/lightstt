"""Prepare a disposable clipboard probe the same way on Linux and macOS."""

from pathlib import Path
import re
import subprocess
import sys


def source(arm, mode):
    if arm == "1":
        return Path("Sources/LightTTS/Platform/macOS/Insertion/ClipboardSession.swift").read_text()
    if arm != "0":
        raise ValueError("expected control or candidate")
    # Preserve the distinct frozen controls. The earlier implementation builds
    # the item array in restore and has no retry loop or revision variable.
    blob = (
        "bfd6da5640267d0b65ac8d72c34f276b59f8e229"
        if mode in ("--stages", "--pool")
        else "9d2e610c454499fb1b134a6b4f39c0068a90ec93"
    )
    return subprocess.check_output(["git", "cat-file", "blob", blob], text=True, timeout=30)


def instrument(swift, stages):
    # Both implementations enter restore once. Measure the whole method,
    # independent of its parameter list and the implementation of rollback.
    swift, count = re.subn(
        r"(?m)^[ \t]*private\s+func\s+restore\s*\([^{}]*\)\s*\{",
        r"""\g<0>
        precondition(BoardCost.restore.isEmpty)
        BoardCost.restore = BoardCost.sample()
        defer { BoardCost.restore += BoardCost.sample() }""",
        swift,
    )
    if count != 1:
        raise ValueError(f"expected one clipboard restore method, found {count}")
    if not stages:
        return swift
    for code, label in enumerate(
        [
            "guard let items = board.pasteboardItems",
            "let original: [Snapshot.Item]",
            "guard let prepared = Snapshot.prepare(",
            "return Capture(count: count, original: Snapshot",
            "let cleared = board.clearContents()",
            "Diagnostics.shared.record(.clipboardVerified",
            "var revision = expected",
            "if items.isEmpty || board.writeObjects(items)",
            "if verified(snapshot, at: revision)",
            "restored = (expected, revision)",
        ]
    ):
        if swift.count(label) != 1:
            raise ValueError(f"clipboard stage {code} has no unique location")
        swift = swift.replace(label, f"BoardCost.stage({code}); " + label)
    return swift


if __name__ == "__main__":
    _, arm, mode = sys.argv
    sys.stdout.write(instrument(source(arm, mode), mode == "--stages"))
