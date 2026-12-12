#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
if [[ ${1:-} == sound ]]; then export SLICE=sound; fi
tmp=$(mktemp -d)
root="$PWD"
src="$tmp/source"
mkdir -p "$src"
git archive HEAD Sources Tests Package.swift Package.resolved | tar -xC "$src"
clang -O2 -c scripts/regions/memory.c -o "$tmp/study.o"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cp scripts/lab/resources.py scripts/regions/probe.py "$tmp"
python3 scripts/regions/probe.py "$src"
for mode in speed size; do
    if [[ ${SLICE:-} == sound && $mode == size ]]; then break; fi
    opts=()
    if [[ $mode == size ]]; then opts=(-Xswiftc -Osize); fi
    if [[ $mode == speed ]]; then
        swift build -c release --product LightTTS --package-path "$src" -Xlinker "$tmp/study.o"
    else
        swift build -c release --product LightTTS --package-path "$src" -Xlinker "$tmp/study.o" "${opts[@]}"
    fi
    bin=$(swift build -c release --show-bin-path --package-path "$src")
    cp "$bin/LightTTS" "$tmp/$mode"
done
cp -R "$bin"/*.bundle "$tmp/"
cd "$tmp"
python3 -u probe.py
