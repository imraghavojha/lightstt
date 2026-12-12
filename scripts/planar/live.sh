#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
root="$PWD"
tmp=$(mktemp -d)
src="$tmp/source"
mkdir -p "$src"
pin=7fba83ae05cc53eddba695b1f88940ba7d32c613
git archive "$pin" Tests Package.swift Package.resolved | tar -xC "$src"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
for name in main candidate; do
    git archive "$pin" Sources | tar -xC "$src"
    python3 scripts/lab/live-cost.py "$src"
    python3 scripts/planar/bridge.py "$src" "$name"
    find "$src/Sources" -type f -exec touch {} +
    swift build -c release --product LightTTS --package-path "$src"
    bin=$(swift build -c release --show-bin-path --package-path "$src")
    mv "$src/Sources" "$tmp/$name-src"
    cp "$bin/LightTTS" "$tmp/$name"
done
cp -R "$bin"/*.bundle "$tmp/"
cd "$tmp"
python3 -u "$root/scripts/lab/live-cost.py"
