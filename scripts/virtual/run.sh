#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
git archive HEAD Sources Tests Package.swift Package.resolved | tar -xC "$tmp"
python3 scripts/virtual/check.py "$tmp"
swift build -c release --product LightTTS --package-path "$tmp"
bin="$(swift build -c release --show-bin-path --package-path "$tmp")"
if [[ ${RATE:-0} == 1 ]]; then
    result=0
    for mode in direct fallback; do
        RATE_MODE=$mode python3 scripts/virtual/check.py "$tmp" "$bin/LightTTS" || result=1
    done
    exit "$result"
elif [[ ${DUAL:-0} == 1 ]]; then
    swiftc -O -parse-as-library Sources/LightTTS/Platform/macOS/Capture/DeviceInput.swift \
        Tests/VirtualInput/Planes.swift -o "$tmp/planes"
    "$tmp/planes"
    result=0
    for mode in direct format failure; do
        echo "Checking $mode"
        INJECT="$mode" python3 scripts/virtual/check.py "$tmp" "$bin/LightTTS" || result=1
    done
    exit "$result"
else
    python3 scripts/virtual/check.py "$tmp" "$bin/LightTTS"
fi
