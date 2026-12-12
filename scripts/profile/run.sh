#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
src="$tmp/source"
mkdir -p "$src"
git archive HEAD Sources Tests Package.swift Package.resolved |tar -xC "$src"
clang -O2 -c scripts/profile/threads.c -o "$tmp/threads.o"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
python3 scripts/lab/live-cost.py "$src"
python3 scripts/profile/measure.py "$src"
swift build -c release --product LightTTS --package-path "$src" -Xlinker "$tmp/threads.o"
bin=$(swift build -c release --show-bin-path --package-path "$src")
cp "$bin/LightTTS" "$tmp/measure"
cp -R "$bin"/*.bundle "$tmp/"
cp scripts/lab/resources.py "$tmp/"
cd "$tmp"
PYTHONPATH="$tmp" python3 -u "$root/scripts/profile/measure.py"
