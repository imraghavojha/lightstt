#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
swiftc -parse-as-library -O -whole-module-optimization Sources/LightTTSRuntime/Capture/PCM16k.swift \
    Sources/LightTTS/Platform/macOS/Capture/CaptureStorage.swift scripts/storage/Memory.swift -o "$tmp/memory"
"$tmp/memory"
if [[ ${1:-} == --cost ]];then
    if [[ $(uname -s) == Darwin ]];then
        [[ "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
        clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
        cp scripts/lab/resources.py "$tmp"
    fi
    cp scripts/storage/compare.py "$tmp"
    ( cd "$tmp"; python3 -u compare.py ./memory )
fi
