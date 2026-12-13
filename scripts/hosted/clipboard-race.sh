#!/usr/bin/env bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $GITHUB_ACTIONS == true && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
python3 scripts/hosted/prepare_clipboard.py "$tmp"
swiftc -O -parse-as-library -module-name LightTTSRuntime -emit-module -emit-library \
  $(find "$tmp"/LightTTSRuntime -name '*.swift') \
  -emit-module-path "$tmp/LightTTSRuntime.swiftmodule" -o "$tmp/libLightTTSRuntime.dylib"
swiftc -O -parse-as-library -L "$tmp" -I "$tmp" -lLightTTSRuntime -Xlinker -rpath -Xlinker "$tmp" \
    "$tmp/ClipboardSession.swift" Tests/Hosted/ClipboardRace.swift -o "$tmp/check"
"$tmp/check"
