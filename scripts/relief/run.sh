#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
src="$tmp/source"
mkdir -p "$src"
git archive HEAD Sources Tests Package.swift Package.resolved |tar -xC "$src"
clang -O2 -c scripts/relief/memory.c -o "$tmp/trial.o"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
python3 scripts/relief/test.py "$src"
swift build -c release --product LightTTS --package-path "$src" -Xlinker "$tmp/trial.o"
bin=$(swift build -c release --show-bin-path --package-path "$src")
cp "$bin/LightTTS" "$tmp/measure"
cp -R "$bin"/*.bundle "$tmp/"
cp scripts/lab/resources.py scripts/relief/test.py "$tmp/"
cd "$tmp"
python3 -u test.py
