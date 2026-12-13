#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
capture=Sources/LightTTS/Platform/macOS/Capture
if [[ ${1:-} == --synthetic ]]; then
    swiftc -O -parse-as-library "$capture/MicrophoneStream.swift" "$capture/InputBlock.swift" scripts/lab/Blocks.swift -o "$tmp/blocks"
    "$tmp/blocks"
    exit
fi
src="$tmp/source"
mkdir -p "$src"
git archive HEAD Sources Tests Package.swift Package.resolved | tar -xC "$src"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cp Tests/Hosted/InputCost.swift "$src/Sources/LightTTS/"
python3 scripts/lab/profile-blocks.py "$src"
swift build -c release -Xswiftc -DLIGHTTTS_LIVE --product LightTTS --package-path "$src"
bin=$(swift build -c release --show-bin-path --package-path "$src")
cd "$tmp"
python3 -u "$root/scripts/lab/profile-blocks.py" "$bin/LightTTS" run
