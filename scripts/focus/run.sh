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
for item in control combined fast paired; do
    if [[ $item == control ]]; then
        git show 5e6f472:Sources/LightTTS/FocusTarget.swift > "$tmp/Target.swift"
    elif [[ $item == combined ]]; then
        git show a3c0484:Sources/LightTTS/FocusTarget.swift > "$tmp/Target.swift"
    elif [[ $item == paired ]]; then
        git show 844ef24:Sources/LightTTS/FocusTarget.swift > "$tmp/Target.swift"
    else
        cp Sources/LightTTS/FocusTarget.swift "$tmp/Target.swift"
    fi
    swiftc -O -parse-as-library -L "$tmp" -I "$tmp" -lLightTTSRuntime -Xlinker -rpath -Xlinker "$tmp" \
      Sources/LightTTS/Platform/macOS/Insertion/*.swift "$tmp/Target.swift" \
      scripts/focus/Publish.swift -o "$tmp/$item"
done
cd "$tmp"
PYTHONPATH="$root/scripts/lab" python3 -u "$root/scripts/focus/run.py"
