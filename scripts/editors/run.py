"""Check a disposable TextEdit document and an offline WebKit client on an Apple VM."""

from pathlib import Path
import json
import os
import re
import select
import subprocess
import sys
import time

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
assert __debug__
label = sys.argv[1]
assert label in ("textedit", "web")


def report(key, data):
    print("LAB", label + "." + key, json.dumps(data, separators=(",", ":")), flush=True)


def read(p, kind, code=None):
    if code is not None:
        p.stdin.write(f"{code}\n".encode())
    assert select.select([p.stdout], [], [], 30)[0], "receiver timeout"
    line = p.stdout.readline().strip()
    if re.fullmatch(rb"FAULT \d+", line):
        report("receiverFault", int(line.split()[1]))
    assert re.fullmatch(kind + rb"( \d+)+", line), f"invalid receiver stage ({p.poll()})"
    return list(map(int, line.split()[1:]))


def publish(*args):
    out = subprocess.run(["./Publisher", label, *args], capture_output=True, timeout=54)
    signals = []
    for line in out.stdout.splitlines():
        if re.fullmatch(rb"(?:FAULT|NOEDITOR|EVIDENCE|UNDO)(?: \d+)+", line):
            kind, *numbers = line.split()
            values = list(map(int, numbers))
            report(kind.decode().lower(), values)
            if kind == b"EVIDENCE":
                signals.append(values)
    report("publisher", [out.returncode])
    return signals, out.returncode


def textedit():
    document = Path.cwd() / "LightTTS-Editor-Test.txt"
    document.write_bytes(b"start OLD end")
    app = subprocess.Popen(
        ["/usr/bin/open", "-n", "-W", "-a", "/System/Applications/TextEdit.app", str(document)],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    try:
        rows, status = publish(str(document))
        assert status == 0 and app.wait(timeout=20) == 0
        assert len(rows) == 4
        for i, row in enumerate(rows):
            assert row == [i, 1, 1, 1, 1, 1, 1, i + 1, i + 1, 0, i + 1]
        assert document.read_bytes() == b"start OLD end"
        report("checked", len(rows))
    finally:
        if app.poll() is None:
            app.kill()
            app.wait()


def web():
    editor = subprocess.Popen(
        ["Page.app/Contents/MacOS/Page", sys.argv[2]],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        bufsize=0,
    )
    try:
        assert read(editor, b"ONLINE") == [editor.pid]
        count = 0
        errors = []
        for i in [0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 16, 20]:
            assert read(editor, b"READY", i) == [i]
            assert read(editor, b"STOCK", 200 + i) == [i]
            direct = read(editor, b"RESULT", 100 + i)
            report("stock", direct)
            assert read(editor, b"READY", i) == [i]
            rows, status = publish(str(editor.pid), str(i))
            time.sleep(0.1)
            result = read(editor, b"RESULT", 100 + i)
            report("dom", result)
            ok = int(i < 12)
            if (
                status != 0
                or result[:8] != [i, 1, ok, 0, 1, 1, 1, 1]
                or len(rows) != 1
                or direct != result
            ):
                errors.append(i)
                continue
            (entry,) = rows
            observed = entry[5]
            if (
                entry != [i, entry[1], 1, 1, 1, observed, 1, 1, observed, 1 - observed, 1]
                or observed > ok
            ):
                errors.append(i)
            elif entry[1] and observed != ok:
                errors.append(i)
            else:
                count += 1
        editor.stdin.write(b"-1\n")
        assert editor.wait(timeout=15) == 0
        report("failures", errors)
        assert not errors and count == 14
        report("checked", count)
    finally:
        if editor.poll() is None:
            editor.kill()
            editor.wait()


if label == "web":
    web()
else:
    textedit()
