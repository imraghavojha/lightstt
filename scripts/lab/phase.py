from pathlib import Path
import json, os, re, select, struct, subprocess, sys, wave

tmp = Path(sys.argv[1])
assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted" and tmp.resolve() == Path.cwd().resolve()
if len(sys.argv) == 3:
    # Foundation can choose its own per-user temp directory even with TMPDIR.
    # Use one unique scratch directory, as in the paired release comparison.
    source = tmp / "source/Sources/LightTTS/History/HistoryLibrary.swift"
    before = source.read_text()
    marker = "? FileManager.default.temporaryDirectory.appendingPathComponent("
    assert before.count(marker) == 1
    source.write_text(
        before.replace(
            marker,
            '? URL(fileURLWithPath: ProcessInfo.processInfo.environment["LAB_ROOT"]!, isDirectory: true).appendingPathComponent(',
        )
    )
    sys.exit()
from resources import report, rounded, sample
from page_objects import scan

expected = [[phase, i] for phase in range(7) for i in range(0, 1501, 100)]
samples = []
with wave.open("empty.wav", "wb") as f:
    f.setparams((1, 2, 16000, 64, "NONE", "not compressed"))
    f.writeframes(bytes(128))
env = dict(
    os.environ,
    LIGHTTTS_TEST_AUDIO=str(tmp / "empty.wav"),
    LIGHTTTS_TEST_MODEL="no-model",
    TMPDIR=str(tmp) + "/",
    LAB_ROOT=str(tmp),
)
app = tmp / "exercise.app/Contents/MacOS/LightTTS"
child = subprocess.Popen([app], env=env, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0)
try:
    while True:
        assert select.select([child.stdout], [], [], 80)[0], "timeout"
        line = child.stdout.readline()
        if not line:
            break
        if re.fullmatch(rb"PHASEFAULT [0-9]+\n", line):
            report("phase.fault", int(line.split()[1]))
            raise AssertionError("missing release postcondition")
        if re.fullmatch(rb"PHASE [0-9]+ [0-9]+ [0-9]+\n", line):
            p, n, count = map(int, line.split()[1:])
            assert [p, n] == expected[len(samples)]
        if re.fullmatch(rb"HEAP [0-9]+ [0-9]+ [0-9]+\n", line):
            heap = list(map(int, line.split()[1:]))
            samples.append([p, n])
            report("phase.sample", [p, n, count, *heap, *rounded(sample(child.pid))])
            if n in (0, 700, 1500):
                scan(child.pid, [p, n])
                Path("sampled").touch()
    code = child.wait(timeout=20)
    report("phase.quit", [len(samples), code])
    assert code == 0 and samples == expected
    indexes = list(tmp.rglob("LightTTS-Fixture/history.json"))
    assert len(indexes) == 1
    entries = json.loads(indexes[0].read_bytes())
    assert [i["text"] for i in entries] == [f"take-{i}" for i in range(4500, 4000, -1)]
    files = {p.name for p in (indexes[0].parent / "Recordings").glob("*.wav")}
    assert files == {i["audioFile"] for i in entries} and len(files) == 500
    payload = struct.pack("<f", 0.125) * 16000
    for i in entries:
        assert i["audioFile"] == i["id"] + ".wav" and len(i["waveform"]) > 0
        data = (indexes[0].parent / "Recordings" / i["audioFile"]).read_bytes()
        assert data[:4] == b"RIFF" and data[44:] == payload
    report("phase.kept", len(files))
finally:
    if child.poll() is None:
        child.kill()
        child.wait()
