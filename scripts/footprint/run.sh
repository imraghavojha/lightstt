#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
root=$PWD
src="$tmp/source"
mkdir -p "$src"
git archive HEAD Sources Tests Package.swift Package.resolved |tar -xC "$src"
python3 scripts/footprint/measure.py "$src"
clang -O2 -c scripts/footprint/engine.c -o "$tmp/profile.o"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
swift build -c release --product LightTTSEngine --package-path "$src" -Xlinker "$tmp/profile.o"
bin=$(swift build -c release --show-bin-path --package-path "$src")
cp scripts/lab/resources.py "$tmp/"
cd "$tmp"
python3 "$root/scripts/lab/fixtures.py"
PYTHONPATH="$tmp" python3 -u "$root/scripts/footprint/measure.py" "$bin/LightTTSEngine" run
