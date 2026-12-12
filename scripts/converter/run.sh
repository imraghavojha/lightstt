#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
swiftc -parse-as-library -O -whole-module-optimization Sources/LightTTS/Platform/macOS/Capture/MicrophoneStream.swift scripts/converter/*.swift -o "$RUNNER_TEMP/convert"
status=0
for i in 0 1 2 3; do
    "$RUNNER_TEMP/convert" "$i" || status=$?
done
exit "$status"
