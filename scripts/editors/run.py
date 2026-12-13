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
parity = os.getenv("EDITOR_TEST", "raw") == "parity"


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
    challenged = []
    for line in out.stdout.splitlines():
        if re.fullmatch(
            rb"(?:FAULT|READ|ABSENT|SINGLE|NOEDITOR|EVIDENCE|UNDO|UNEXPECTED|RETRIED|SAFETY)(?: \d+)+",
            line,
        ):
            kind, *numbers = line.split()
            values = list(map(int, numbers))
            report(kind.decode().lower(), values)
            if kind == b"SAFETY":
                challenged.append(values)
            if kind == b"EVIDENCE":
                signals.append(values)
    if os.getenv("EDITOR_MISS"):
        n = out.stderr.splitlines().count(b"FAULT injected")
        report("injected", [n])
        assert n == 4
    report("publisher", [out.returncode])
    if "--challenge" in args:
        assert challenged == [[int(args[1]), 0, 1]], "Return decision missing or incorrect"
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
        if status == 0 or len(rows) == 4:
            assert app.wait(timeout=20) == 0
        assert document.read_bytes() == b"start OLD end"
        assert status == 0 and len(rows) == 4
        for i, row in enumerate(rows):
            assert row == [i, 1, 1, 1, 1, 1, 1, i + 1, i + 1, 0, i + 1]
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
        normalized = []
        for i in [0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 16, 20]:
            assert read(editor, b"READY", i) == [i]
            assert read(editor, b"STOCK", 200 + i) == [i]
            direct = read(editor, b"RESULT", 100 + i)
            report("stock", direct)
            assert read(editor, b"READY", i) == [i]
            expected_change = i in (1, 5, 9)
            flags = ["--challenge"] if parity and (expected_change or i >= 12) else []
            rows, status = publish(str(editor.pid), str(i), *flags)
            time.sleep(0.1)
            result = read(editor, b"RESULT", 100 + i)
            report("dom", result)
            ok = int(i < 12)
            width = [11, 14, 3360, 16][i % 4]
            final = width + 10 if ok else 13
            exact = [i, 1, ok, 0, 1, 1, 1, 1, 1, 1, width, width, final, final, 0]
            # WebKit's stock plain-text path normalizes these three fixture strings.
            # Track this receiver property separately. Raw equality remains a hard check.
            nfc = [i, 1, 1, 0, 0, 1, 1, 0, 1, 1, 13, 14, 23, 24, 0]
            if direct == result == nfc:
                normalized.append(i)
            if (
                status != 0
                or result != (nfc if parity and expected_change else exact)
                or len(rows) != 1
                or direct != result
            ):
                errors.append(i)
                continue
            (entry,) = rows
            observed = entry[5]
            if parity and expected_change:
                ok = 0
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
        report("normalized", normalized)
        report("failures", errors)
        if parity:
            assert normalized == [1, 5, 9]
        assert not errors and count == 14
        report("checked", count)
    finally:
        if editor.poll() is None:
            editor.kill()
            editor.wait()


if label == "web":
    web()
else:
    repeats = int(os.getenv("EDITOR_REPEATS", "1"))
    assert 1 <= repeats <= 40
    failures = []
    for index in range(repeats):
        report("launch", index)
        try:
            textedit()
        except (AssertionError, subprocess.TimeoutExpired):
            failures.append(index)
            # Only launch the next test once TextEdit has actually exited.
            if subprocess.run(["pgrep", "-x", "TextEdit"], capture_output=True).returncode != 1:
                raise
    assert not failures, failures
