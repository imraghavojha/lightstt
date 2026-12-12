#!/bin/bash
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && ${RUNNER_ENVIRONMENT:-} == github-hosted && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
base=6090f82c45e584e778ac696627fb43e2e1238eeb
git worktree add --detach "$tmp/main" "$base"
# SwiftPM treats main.swift as top-level code, incompatible with @main in this multi-file target.
mv "$tmp/main/Sources/LightTTSEngine/main.swift" "$tmp/main/Sources/LightTTSEngine/Helper.swift"
scripts/ci-model.sh
clang -O2 -fobjc-arc -dynamiclib -framework AppKit -framework QuartzCore scripts/measure/probe.m -o "$tmp/probe.dylib"
say -v Daniel -r 140 -o "$tmp/in.aiff" 'The quick brown fox jumps over the lazy dog.'
afconvert "$tmp/in.aiff" "$tmp/in.wav" -f WAVE -d LEI16@16000 -c 1
for name in main candidate; do
    src="$tmp/main"
    if [[ $name == candidate ]]; then
        # Reuse only matching SwiftPM dependencies. Replace every source in the disposable checkout.
        git archive HEAD Package.swift | tar -x -C "$src"
        python3 scripts/lab/check_manifest.py HEAD "$src"
        cmp Package.swift "$src/Package.swift"
        cmp Package.resolved "$src/Package.resolved"
        mv "$src/Sources" "$tmp/baseline-sources"
        git archive HEAD Sources scripts/build-app.sh | tar -x -C "$src"
        cmp scripts/build-app.sh "$src/scripts/build-app.sh"
        find "$src/Sources" -type f -exec touch {} +
        diff -qr Sources "$src/Sources"
    fi
    python3 scripts/measure/observe.py "$src"
    app="$tmp/$name.app"
    LIGHTTTS_APP_OUTPUT="$app" LIGHTTTS_TEST_ADHOC=1 "$src/scripts/build-app.sh"
    if [[ $name == candidate ]]; then
        sha=$(git rev-parse HEAD)
        /usr/libexec/PlistBuddy -c "Set :LightTTSRevision ${sha:0:12}" "$app/Contents/Info.plist"
    fi
    /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.lighttts.measure.$name" "$app/Contents/Info.plist"
    codesign --force --deep --sign - "$app"
    defaults write "com.lighttts.measure.$name" autoPaste -bool false
    defaults write "com.lighttts.measure.$name" closeAfterTranscription -bool true
    defaults write "com.lighttts.measure.$name" keepModelLoaded -bool true
done
cd "$tmp"
python3 -u "$root/scripts/measure/paired.py"
