#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
src="$tmp/source"
base=010d03d556ec71ccaaca11db5b6e8329c12bceff
mkdir -p "$src"
git archive "$base" Tests Package.swift Package.resolved | tar -xC "$src"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cp scripts/lab/resources.py scripts/storage/paired.py "$tmp"
for name in array pages; do
    revision="$base"
    if [[ $name == pages ]]; then revision=HEAD; fi
    echo "$name $(git rev-parse "$revision")"
    for path in Package.swift Package.resolved; do git show "$revision:$path" | cmp "$src/$path" -; done
    git archive "$revision" Sources | tar -xC "$src"
    app="$src/Sources/LightTTS"
    echo >> "$app/AudioCapture.swift"
    cat scripts/storage/FullCapture.swift >> "$app/AudioCapture.swift"
    sed -i '' 's/delegate?.catalogDidLoad()/delegate?.catalogDidLoad(); AudioCapture.runCost()/' "$app/LightTTSApp.swift"
    find "$src/Sources" -type f -exec touch {} +
    if [[ $name == pages ]]; then
        swift build -c release --product LightTTS --package-path "$src" -Xswiftc -DCAPTURE_REGIONS
    else
        swift build -c release --product LightTTS --package-path "$src"
    fi
    bin=$(swift build -c release --show-bin-path --package-path "$src")
    cp "$bin/LightTTS" "$tmp/$name"
    mv "$src/Sources" "$tmp/$name-source"
done
cp -R "$bin"/*.bundle "$tmp/"
cd "$tmp"
python3 -u paired.py
