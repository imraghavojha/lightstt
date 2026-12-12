#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
audio=Sources/LightTTSRuntime/Audio/AudioProcessing.swift
git show "4bfefda431df41c64f5a0524a3556f8984d6287a:$audio" | sed -e 's/AudioProcessing/PriorProcessing/g' -e 's/RecordingSegment/PriorSegment/g' > "$tmp/Original.swift"
swiftc -parse-as-library -O -whole-module-optimization "$tmp/Original.swift" "$audio" \
    Sources/LightTTSRuntime/Capture/PCM16k.swift scripts/filters/Powers.swift -o "$tmp/probe"
"$tmp/probe"
