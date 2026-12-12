#!/bin/bash
set -euo pipefail
tmp=$(mktemp -d)
src=Sources/LightTTS/HistoryArchive.swift
{ echo 'import Foundation'; sed -n '/^struct HistoryEntry:/,/^}/p' "$src"; } > "$tmp/Entry.swift"
swiftc -O -parse-as-library "$tmp/Entry.swift" Sources/LightTTSRuntime/Audio/AudioProcessing.swift scripts/history/{Variants,Study,Streams}.swift -o "$tmp/study"
root=$PWD
if [[ $(uname -s) == Darwin ]]; then
    [[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
    clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
fi
cd "$tmp"
PYTHONPATH="$root/scripts/lab" python3 -u "$root/scripts/history/cost.py"
