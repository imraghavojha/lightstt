#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
audio=Sources/LightTTSRuntime/Audio/AudioProcessing.swift
pcm=Sources/LightTTSCore/PCMExchange.swift
git show "6090f82c45e584e778ac696627fb43e2e1238eeb:$audio" | sed -e 's/AudioProcessing/OriginalProcessing/g' -e 's/RecordingSegment/OriginalSegment/g' > "$tmp/Original.swift"
git show "0db5563f5148d07a4a0fa47de7ddac07848c0fa0:$pcm" | sed -e 's/PCMExchange/PriorExchange/g' >"$tmp/Prior.swift"
swiftc -parse-as-library -O -whole-module-optimization "$tmp/Prior.swift" "$tmp/Original.swift" "$audio" "$pcm" \
    Sources/LightTTSRuntime/Capture/PCM16k.swift scripts/filters/Compare.swift -o "$tmp/trial"
if [[ $(uname -s) == Darwin ]];then
    [[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
    clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
    cp scripts/lab/resources.py "$tmp"
fi
cp scripts/filters/cost.py "$tmp"
cd "$tmp"
python3 -u cost.py
