#!/bin/bash
set -euo pipefail
[[ $GITHUB_ACTIONS == true && $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
root=$PWD
tmp=$(mktemp -d)
src="$tmp/src"
mkdir -p "$src"
git archive HEAD Sources Tests Package.swift Package.resolved | tar -xC "$src"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
clang -O2 -fobjc-arc -framework Foundation -framework AVFoundation -framework CoreAudio scripts/lab/iofloor.m -o "$tmp/floor"
python3 scripts/lab/live-cost.py "$src"
python3 scripts/lab/iofloor.py "$src"
swift build -c release --product LightTTS --package-path "$src"
bin="$(swift build -c release --show-bin-path --package-path "$src")"
cd "$tmp"
python3 -u "$root/scripts/lab/iofloor.py" "$bin/LightTTS" run
