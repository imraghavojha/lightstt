#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
root=$PWD
scratch=$(mktemp -d)
model="$HOME/Library/Application Support/LightTTS/Models/parakeet-tdt-0.6b-v3"
base=https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v3-coreml/resolve/7dd20fe6b1797d35f5e3307e8b1732d9a178edfe/mlpackages/Encoder.mlpackage
cd "$scratch"
python3 -m venv ./py
py/bin/python -m pip install --only-binary :all: --require-hashes --no-deps -r "$root/scripts/encoder/requirements.txt"
curl --proto '=https' --retry 4 -fsSL "$base/Manifest.json" -o Manifest.json
curl --proto '=https' --retry 4 -fsSL "$base/Data/com.apple.CoreML/model.mlmodel" -o model.mlmodel
case "$1" in
    control|adaptive|dispatch|branchweights|projections) width=188 ;;
    softmax|sum|48) width=48 ;;
    60) width=60 ;;
    *) exit 2 ;;
esac
py/bin/python "$root/scripts/encoder/specialize.py" . "$model" Short.mlpackage "$1"
time xcrun coremlcompiler compile Short.mlpackage .
swiftc -parse-as-library -O -target arm64-apple-macos14.2 "$root/scripts/encoder/Probe.swift" -o probe
clang -O2 -dynamiclib -framework Foundation "$root/scripts/lab/resources.m" -o resources.dylib
python3 "$root/scripts/lab/fixtures.py"
PYTHONPATH="$root/scripts/lab" python3 -u "$root/scripts/encoder/trial.py" "$model" "$width" "$1"
