#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
git archive HEAD Sources Package.swift Package.resolved Tests | tar -xC "$tmp"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
python3 scripts/launch/experiment.py "$tmp"
clang -O2 -c scripts/launch/zones.c -o "$tmp/zone.o"
swift build -c release --product LightTTS --package-path "$tmp" -Xlinker "$tmp/zone.o"
bin="$(swift build -c release --show-bin-path --package-path "$tmp")"
cd "$tmp"
for arm in 0 1 2 3 4 5 6 7; do
    app="$tmp/Probe$arm.app"
    mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
    cp "$bin/LightTTS" "$app/Contents/MacOS/"
    cp -R "$bin"/*.bundle "$app/Contents/Resources/"
    xcrun strip -S -x "$app/Contents/MacOS/LightTTS"
    cp "$tmp/$arm.plist" "$app/Contents/Info.plist"
    codesign --force --deep --sign - "$app"
    codesign --verify --strict --deep "$app"
done
PYTHONPATH="$root/scripts/lab" python3 -u "$root/scripts/launch/experiment.py"
