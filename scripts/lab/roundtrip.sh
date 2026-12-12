#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
base=6090f82c45e584e778ac696627fb43e2e1238eeb
git show "$base:Sources/LightTTSCore/AudioFileReader.swift" | sed 's/enum AudioFileReader/enum BaselineReader/' > "$tmp/Legacy.swift"
swiftc -parse-as-library -O "$tmp/Legacy.swift" Sources/LightTTSCore/AudioFileReader.swift \
    Sources/LightTTSRuntime/Audio/RecordingWAV.swift Tests/Hosted/AudioRoundTrip.swift -o "$tmp/roundtrip"
"$tmp/roundtrip"
