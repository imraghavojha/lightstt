#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
base=6090f82c45e584e778ac696627fb43e2e1238eeb
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
audio=Sources/LightTTSRuntime/Audio
git show "$base:$audio/AudioProcessing.swift" | sed -e 's/AudioProcessing/OriginalProcessing/g' -e 's/RecordingSegment/OriginalSegment/g' > "$tmp/original.swift"
git show "$base:$audio/RecordingWAV.swift" | sed 's/RecordingWAV/OriginalWAV/g' >> "$tmp/original.swift"
swiftc Sources/LightTTSRuntime/Capture/PCM16k.swift -O -parse-as-library "$tmp/original.swift" "$audio/AudioProcessing.swift" "$audio/RecordingWAV.swift" \
    Sources/LightTTSCore/HistoryPersistence.swift Tests/Hosted/ArchiveComparison.swift -o "$tmp/compare"
"$tmp/compare"
if [[ ${1:-} == --cost ]]; then
    [[ "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
    root=$PWD
    clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
    cd "$tmp"
    python3 -u "$root/scripts/lab/archive.py"
fi
