#!/usr/bin/env bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
source=Sources/LightTTS/Platform/macOS/Capture/MicrophoneStream.swift
git show "6f90a64895e77548064a03d84c7a24265f9afe4a:$source" | awk '/^import / { print; next } /^final class MicrophoneStream/ { output=1; sub("MicrophoneStream","EagerStream") } output' >"$tmp/Eager.swift"
swiftc -parse-as-library -O -whole-module-optimization "$source" "$tmp/Eager.swift" scripts/canonical/Differential.swift -o "$tmp/stream"
"$tmp/stream" 1
git show "a5689f5:$source" | awk '/^import / { print; next } /^final class MicrophoneStream/ { output=1; sub("MicrophoneStream","FirstStream") } output' >"$tmp/First.swift"
swiftc -parse-as-library -O -whole-module-optimization "$source" "$tmp/Eager.swift" "$tmp/First.swift" scripts/canonical/Repeats.swift -o "$tmp/repeat"
"$tmp/repeat"
