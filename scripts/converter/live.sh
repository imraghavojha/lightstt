#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
root="$PWD"
tmp=$(mktemp -d)
src="$tmp/source"
mkdir -p "$src"
git archive HEAD Tests Package.swift Package.resolved | tar -xC "$src"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
for name in main candidate; do
    git archive HEAD Sources | tar -xC "$src"
    if [[ $name == candidate ]]; then
        cp scripts/converter/Converter.swift "$src/Sources/LightTTS/"
        sed -i '' -e 's/var stream: MicrophoneStream?/var stream: Converter?/' \
            -e 's/let stream = MicrophoneStream(unit.format)/let stream = Converter(unit.format)/' "$src/Sources/LightTTS/AudioCapture.swift"
        grep -q 'let stream = Converter(unit.format)' "$src/Sources/LightTTS/AudioCapture.swift"
    fi
    find "$src/Sources" -type f -exec touch {} +
    python3 scripts/lab/live-cost.py "$src"
    sed -i '' 's/InputCost.event(5, samples.count);/precondition(!broken \&\& !samples.isEmpty \&\& samples.allSatisfy { $0 == 0 }); InputCost.event(5, samples.count);/' "$src/Sources/LightTTS/AudioCapture.swift"
    swift build -c release --product LightTTS --package-path "$src"
    bin=$(swift build -c release --show-bin-path --package-path "$src")
    mv "$src/Sources" "$tmp/$name-src"
    cp "$bin/LightTTS" "$tmp/$name"
done
cp -R "$bin"/*.bundle "$tmp/"
cd "$tmp"
python3 -u "$root/scripts/lab/live-cost.py"
