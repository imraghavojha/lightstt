#!/usr/bin/env bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
source=Sources/LightTTS/Platform/macOS/Capture/MicrophoneStream.swift
git show "6f90a64895e77548064a03d84c7a24265f9afe4a:$source" | sed '1,/^final class MicrophoneStream/ { /^import /b; /^final class MicrophoneStream/b; d; }; s/MicrophoneStream/EagerStream/g' >"$tmp/Eager.swift"
sed -i '' 's/^final class MicrophoneStream/final class EagerStream/' "$tmp/Eager.swift"
swiftc -parse-as-library -O -whole-module-optimization "$source" "$tmp/Eager.swift" scripts/canonical/Differential.swift -o "$tmp/stream"
"$tmp/stream" 1
