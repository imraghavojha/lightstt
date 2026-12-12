#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
capture=Sources/LightTTS/Platform/macOS/Capture
if [[ ${1:-} == --synthetic ]]; then
    { echo 'import AVFoundation'; sed -n '/^final class InputBlock {/,/^}/p' "$capture/HALInput.swift"; } > "$tmp/Block.swift"
    swiftc -O -parse-as-library "$capture/MicrophoneStream.swift" "$tmp/Block.swift" scripts/lab/Blocks.swift -o "$tmp/blocks"
    "$tmp/blocks"
    exit
fi
src="$tmp/source"
git worktree add --detach "$src" 6147af3520401dcd64c846e6a60d72fcf23bddc6
for file in "$capture/HALInput.swift" Sources/LightTTSRuntime/Capture/CapturePackets.swift; do
    cp "$file" "$src/$file"
done
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
python3 scripts/lab/live-cost.py "$src"
python3 scripts/lab/profile-blocks.py "$src"
swift build -c release --product LightTTS --package-path "$src"
bin=$(swift build -c release --show-bin-path --package-path "$src")
cd "$tmp"
python3 -u "$root/scripts/lab/profile-blocks.py" "$bin/LightTTS" run
