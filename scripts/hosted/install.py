"""Repair a fresh app-owned directory, run the actual CLI and compare private results."""

import os, subprocess, sys, tempfile
from pathlib import Path

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted" and sys.platform == "darwin"
binary = Path(sys.argv[1]) / "lighttts-cli"
root = Path.home() / "Library/Application Support/LightTTS/Models"
root.mkdir(parents=True, exist_ok=True)


def attempt(*args, timeout=90):
    return subprocess.run([str(binary), *args], capture_output=True, timeout=timeout)


def run(identifier, folder, audio):
    model = root / folder
    assert not model.exists(), "need a fresh disposable runner"
    (model / "Encoder.mlmodelc").mkdir(parents=True)
    first = attempt("transcribe", identifier, audio)
    assert first.returncode != 0 and b"Model is not installed" in first.stderr + first.stdout, (
        "partial model accepted",
        identifier,
    )
    assert attempt("download", identifier, timeout=400).returncode == 0, ("install failed", identifier)
    assert not list(root.glob(".stage-*")), "unfinished transfer"
    assert not list(root.glob(".backup-*")), "backup leaked"
    if "110m" in identifier:
        assert not (model / "Encoder.mlmodelc").exists(), "stale component retained"
    before = attempt("transcribe", identifier, audio)
    assert before.returncode == 0 and before.stdout.strip(), ("load/infer failed", identifier)
    stamp = model.stat().st_ino
    assert attempt("download", identifier, timeout=8).returncode == 0
    assert stamp == model.stat().st_ino, "unnecessary reinstall"
    after = attempt("transcribe", identifier, audio)
    assert after.returncode == 0 and before.stdout == after.stdout, "repeat mismatch"
    print("PASS install, repair, inference, repeat", identifier, flush=True)


with tempfile.TemporaryDirectory() as tmp:
    audio = str(Path(tmp) / "generated.aiff")
    subprocess.run(
        [
            "say",
            "-v",
            "Daniel",
            "-r",
            "140",
            "-o",
            audio,
            "The quick brown fox jumps over the lazy dog.",
        ],
        check=True,
    )
    for identifier, folder in [
        ("parakeet-tdt-ctc-110m", "parakeet-tdt-ctc-110m"),
        ("parakeet-v3", "parakeet-tdt-0.6b-v3"),
    ]:
        run(identifier, folder, audio)
