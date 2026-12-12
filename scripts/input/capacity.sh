#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
src="$tmp/source"
mkdir -p "$src"
git archive HEAD Sources Tests Package.swift Package.resolved | tar -xC "$src"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cp scripts/lab/resources.py scripts/input/capacity.py "$tmp"
app="$src/Sources/LightTTS"
echo >> "$app/AudioCapture.swift"
cat scripts/input/Capacity.swift >> "$app/AudioCapture.swift"
sed -i '' 's/delegate?.catalogDidLoad()/delegate?.catalogDidLoad(); AudioCapture.runCost()/' "$app/LightTTSApp.swift"
swift build -c release --product LightTTS --package-path "$src"
bin=$(swift build -c release --show-bin-path --package-path "$src")
cd "$tmp"
python3 -u capacity.py "$bin/LightTTS"
