#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if [[ $(uname -s) == Darwin ]]; then
    [[ "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
    clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
    cp scripts/lab/resources.py "$tmp"
fi
base=bcb996ee7266f0cd7791d055968ee666776ead06
sources=(Sources/LightTTSRuntime/Capture/PCM16k.swift Sources/LightTTS/Platform/macOS/Capture/CaptureStorage.swift Sources/LightTTSRuntime/Audio/AudioProcessing.swift)
git archive "$base" "${sources[@]}" | tar -x -C "$tmp"
for name in previous candidate; do
    args=()
    for file in "${sources[@]}"; do
        if [[ $name == previous ]]; then args+=("$tmp/$file"); else args+=("$file"); fi
    done
    if [[ $name == previous ]]; then args+=(-DPRIOR_STORAGE); fi
    swiftc -O -whole-module-optimization -parse-as-library "${args[@]}" scripts/storage/Silence.swift -o "$tmp/$name"
done
cp scripts/storage/silence.py "$tmp"
( cd "$tmp"; python3 -u silence.py )
