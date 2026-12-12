#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 && $(sysctl -n hw.model) == VirtualMac* ]]
root=$PWD
tmp=$(mktemp -d)
src="$tmp/source"
mkdir "$src"
git archive HEAD | tar -x -C "$src"
python3 scripts/lab/install_exercise.py "$src"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
clang -O2 -dynamiclib scripts/lab/children.c -o "$tmp/children.dylib"
key=Sources/LightTTSRuntime/Transcription/TranscriptionService.swift
for name in control candidate; do
    if [[ $name == control ]]; then
        git show "8e2d85bf1211140d1d43ef3fcbe32d998c02decf:$key" > "$src/$key"
    else
        cp "$key" "$src/$key"
    fi
    app="$tmp/$name.app"
    LIGHTTTS_APP_OUTPUT="$app" LIGHTTTS_TEST_ADHOC=1 "$src/scripts/build-app.sh"
    domain=com.lighttts.test.retrial.$name
    /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $domain" "$app/Contents/Info.plist"
    codesign --force --deep --sign - "$app"
    codesign --verify --deep --strict "$app"
    defaults write "$domain" selectedModel -string parakeet-v3
    defaults write "$domain" autoPaste -bool false
    defaults write "$domain" keepModelLoaded -bool true
    defaults write "$domain" closeAfterTranscription -bool true
    defaults write "$domain" soundEffects -string Off
    defaults write "$domain" recordingSound -string None
done
cd "$tmp"
python3 -u "$root/scripts/lab/expected.py" "$root"
round=0
for product in control candidate candidate control; do
    python3 -u "$root/scripts/lab/retry_cost.py" "$round" "$product"
    round=$((round+1))
done
