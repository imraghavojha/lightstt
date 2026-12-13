#!/bin/bash
set -euo pipefail
[[ "$GITHUB_ACTIONS" == true && "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
clang -O2 -fobjc-arc -framework CoreAudio -framework Foundation scripts/players/SilentOutput.m -o "$tmp/silent"
swiftc -parse-as-library -O Sources/LightTTS/Platform/macOS/Audio/OutputActivity.swift scripts/players/OutputWatch.swift -o "$tmp/watch"
cp scripts/players/output.py "$tmp"
cd "$tmp"
python3 -u output.py
