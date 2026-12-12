#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
root="$PWD"
src="$tmp/source"
mkdir -p "$src"
git archive HEAD Sources Tests Package.swift Package.resolved | tar -xC "$src"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cp scripts/lab/resources.py "$tmp"
for mode in base scoped; do
    git archive HEAD Sources | tar -xC "$src"
    find "$src/Sources" -type f -exec touch {} +
    python3 scripts/render/trial.py "$src" "$mode"
    swift build -c release --product LightTTS --package-path "$src"
    bin=$(swift build -c release --show-bin-path --package-path "$src")
    cp "$bin/LightTTS" "$tmp/$mode"
done
cp -R "$bin"/*.bundle "$tmp/"
cp scripts/render/trial.py "$tmp"
cd "$tmp"
python3 -u trial.py
