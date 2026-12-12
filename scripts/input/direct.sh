#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
src="$tmp/source"
mkdir -p "$src"
git archive HEAD Sources Tests Package.swift Package.resolved | tar -xC "$src"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cp scripts/lab/{resources,live-cost}.py "$tmp"
for mode in main candidate; do
    if [[ $mode == candidate ]]; then
        target="$src/Sources/LightTTS/Platform/macOS/Capture/HALInput.swift"
        sed -n '/^final class InputBlock {/,/^}/p' "$target" > "$tmp/Block.swift"
        cat scripts/input/Direct.swift "$tmp/Block.swift" > "$target"
        # Before activation only the registered object can be read. The
        # second check must still use the ID observed in the I/O callback.
        sed -i '' 's/guard InputDevice.matches(unit.device, expected: expected), let stream/guard InputDevice.matches(expected.device, expected: expected), let stream/' "$src/Sources/LightTTS/AudioCapture.swift"
        grep -q 'guard isActive, unit.healthy, InputDevice.matches(unit.device, expected: expected)' "$src/Sources/LightTTS/AudioCapture.swift"
    else
        python3 scripts/lab/live-cost.py "$src"
        sed -i '' -e 's/InputCost.event(5, samples.count);/precondition(!broken \&\& samples.allSatisfy { $0 == 0 }); InputCost.event(5, samples.count);/' "$src/Sources/LightTTS/AudioCapture.swift"
    fi
    swift build -c release --product LightTTS --package-path "$src"
    bin=$(swift build -c release --show-bin-path --package-path "$src")
    cp "$bin/LightTTS" "$tmp/$mode"
done
cp -R "$bin"/*.bundle "$tmp/"
cd "$tmp"
python3 -u live-cost.py
