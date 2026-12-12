#!/bin/bash
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
base=6090f82c45e584e778ac696627fb43e2e1238eeb
git worktree add --detach "$tmp/main" "$base"
# SwiftPM treats main.swift as top-level code, incompatible with @main in this multi-file target.
mv "$tmp/main/Sources/LightTTSEngine/main.swift" "$tmp/main/Sources/LightTTSEngine/Helper.swift"
scripts/ci-model.sh
clang -O2 -fobjc-arc -dynamiclib -framework AppKit -framework QuartzCore scripts/measure/probe.m -o "$tmp/probe.dylib"
say -o "$tmp/in.aiff" 'The quick brown fox jumps over the lazy dog.'
afconvert "$tmp/in.aiff" "$tmp/in.wav" -f WAVE -d LEI16@16000 -c 1
for name in main candidate; do
    src="$root"
    if [[ $name == main ]]; then src="$tmp/main"; fi
    app="$tmp/$name.app"
    LIGHTTTS_APP_OUTPUT="$app" LIGHTTTS_TEST_ADHOC=1 "$src/scripts/build-app.sh"
    /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.lighttts.measure.$name" "$app/Contents/Info.plist"
    codesign --force --deep --sign - "$app"
done
cd "$tmp"
python3 -u "$root/scripts/measure/paired.py"
