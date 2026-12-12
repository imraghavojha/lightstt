#!/bin/bash
set -euo pipefail
[[ $GITHUB_ACTIONS == true && $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
root=$PWD
scripts/lab/receiver.sh "$tmp"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
swiftc -O -parse-as-library -module-name LightTTSRuntime -emit-module -emit-library \
    $(find Sources/LightTTSRuntime -name '*.swift') \
    -emit-module-path "$tmp/LightTTSRuntime.swiftmodule" -o "$tmp/libLightTTSRuntime.dylib"
for arm in control trial; do
    ref=bc2d0a59adedc943311529709b17a3a3c4b37d33
    if [[ $arm == trial ]]; then ref=HEAD; fi
    echo "$arm $(git rev-parse "$ref")"
    mkdir "$tmp/$arm-src"
    git archive "$ref" Sources | tar -xC "$tmp/$arm-src"
    app="$tmp/$arm-src/Sources/LightTTS"
    swiftc -O -parse-as-library -L "$tmp" -I "$tmp" -lLightTTSRuntime -Xlinker -rpath -Xlinker "$tmp" \
        "$app"/Platform/macOS/Insertion/*.swift "$app"/FocusTarget.swift \
        scripts/receipts/Publisher.swift -o "$tmp/$arm"
done
cd "$tmp"
PYTHONPATH="$root/scripts/lab" VIRTUAL_RUNNER=yes python3 -u "$root/scripts/receipts/measure.py"
