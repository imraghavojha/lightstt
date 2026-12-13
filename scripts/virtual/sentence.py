"""Compile a generated public fixture into the ephemeral input-only driver."""

import os, sys, array, wave
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lab"))
from fixtures import sound

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
os.chdir(sys.argv[1])
sound("speech", "The quick brown fox jumps over the lazy dog.")
with wave.open("speech.wav", "rb") as f:
    samples = array.array("h", f.readframes(f.getnframes()))
assert 16000 < len(samples) < 80000 and max(samples) > 0
repeats = 56 * 16000 // len(samples) if os.getenv("LAB_SUSTAINED") == "yes" else 1
Path("TestUtterance.inc").write_text(
    f"static constexpr UInt32 sentenceRepeats = {repeats};\n" +
    "static constexpr SInt16 sentence[]={" + ",".join(map(str, samples)) + "};\n"
)
folder = Path(os.environ["RUNNER_TEMP"]) / "utterance"
folder.mkdir()
(folder / "signal.pcm").write_bytes(Path("speech.pcm").read_bytes() * repeats)
