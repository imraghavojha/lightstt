#!/bin/bash
set -euo pipefail
[[ ${RUNNER_ENVIRONMENT:-} == github-hosted && ${GITHUB_ACTIONS:-} == true && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
swiftc -O -parse-as-library -module-name LightTTSRuntime -emit-module -emit-library \
  $(find Sources/LightTTSRuntime -name '*.swift') \
  -emit-module-path "$tmp/LightTTSRuntime.swiftmodule" -o "$tmp/libLightTTSRuntime.dylib"
clang -fobjc-arc -O2 -c scripts/lab/resources.m -o "$tmp/resources.o"
clang -O2 -c scripts/clipboard/Heap.c -o "$tmp/heap.o"
clang -fobjc-arc -O2 -c scripts/clipboard/Independent.m -o "$tmp/independent.o"
for arm in 0 1; do
    if [[ $arm == 0 ]]; then
        # Incumbent implementation, fixed independently of any experiment branch.
        if [[ ${1:-} == --stages || ${1:-} == --pool ]]; then
            git cat-file blob e344edd15f3c08917bc3c2c4e45ed850e4ef410d > "$tmp/source"
        else
            git cat-file blob 9d2e610c454499fb1b134a6b4f39c0068a90ec93 > "$tmp/source"
        fi
    else
        cp Sources/LightTTS/Platform/macOS/Insertion/ClipboardSession.swift "$tmp/source"
    fi
    sed '/private func restore(_ snapshot: Snapshot, expected: Int) {/a\
        BoardCost.restore = BoardCost.sample(); defer { BoardCost.restore += BoardCost.sample() }
' "$tmp/source" >"$tmp/ClipboardSession.swift"
    if [[ ${1:-} == --stages ]]; then
        python3 scripts/clipboard/steps.py "$tmp/ClipboardSession.swift"
    fi
    grep -q BoardCost.restore "$tmp/ClipboardSession.swift"
    swiftc -O -parse-as-library -L "$tmp" -I "$tmp" -lLightTTSRuntime -Xlinker -rpath -Xlinker "$tmp" \
      "$tmp/resources.o" "$tmp/heap.o" "$tmp/independent.o" -framework ApplicationServices -import-objc-header scripts/clipboard/Independent.h "$tmp/ClipboardSession.swift" scripts/clipboard/BoardCost.swift -o "$tmp/run$arm"
done
if [[ ${1:-} == --stages ]]; then
    for size in 3 2 1 0; do
        for policy in 0 1; do
            for arm in 0 1 1 0; do
                if [[ $policy == 0 ]]; then
                    "$tmp/run$arm" "$arm" "$size"
                else
                    MallocLargeCache=0 "$tmp/run$arm" "$((arm + 2))" "$size"
                fi
            done
        done
    done
    exit
fi
if [[ ${1:-} == --repeat ]]; then
    for arm in 0 1; do
        for size in 3 1; do
            "$tmp/run$arm" "$arm" "$size" 0 repeated
            MallocLargeCache=0 "$tmp/run$arm" "$arm" "$size" 1 repeated
        done
    done
    exit
fi
for trial in {0..7}; do
    for size in {0..3}; do
        first=$(((trial + size) % 2))
        for arm in "$first" "$((1-first))"; do
            "$tmp/run$arm" "$arm" "$size"
        done
    done
done
