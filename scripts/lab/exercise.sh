#!/bin/bash
set -euo pipefail
[[ "$GITHUB_ACTIONS" == true && "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
src="$tmp/source"
mkdir -p "$src"
git archive HEAD | tar -x -C "$src"
python3 scripts/lab/install_exercise.py "$src"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
clang -O2 -dynamiclib "$root/scripts/lab/children.c" -o "$tmp/children.dylib"
app="$tmp/exercise.app"
LIGHTTTS_APP_OUTPUT="$app" LIGHTTTS_TEST_ADHOC=1 "$src/scripts/build-app.sh"
domain=com.lighttts.test.switching
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $domain" "$app/Contents/Info.plist"
codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"
defaults write "$domain" autoPaste -bool false
defaults write "$domain" keepModelLoaded -bool true
defaults write "$domain" closeAfterTranscription -bool true
defaults write "$domain" soundEffects -string Off
defaults write "$domain" recordingSound -string None
cd "$tmp"
LAB_ROTATIONS=0 python3 -u "$root/scripts/lab/exercise.py" "$root"
"$root/scripts/portable.sh" --report switch.json failure.json
if [[ ${LAB_ROTATIONS:-} == 1 ]]; then
    path=Sources/LightTTSRuntime/Transcription/TranscriptionService.swift
    cd "$root"
    base=7174378eef21af276c3df26b795638f9b1282cc8
    [[ $(git diff --name-only "$base" HEAD -- Sources) == "$path" ]]
    git show "$base:$path" > "$src/$path"
    control="$tmp/control.app"
    LIGHTTTS_APP_OUTPUT="$control" LIGHTTTS_TEST_ADHOC=1 "$src/scripts/build-app.sh"
    /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $domain" "$control/Contents/Info.plist"
    codesign --force --deep --sign - "$control"
    codesign --verify --deep --strict "$control"
    cd "$tmp"
    iteration=0
    for arm in control exercise exercise control; do
        defaults write "$domain" selectedModel -string parakeet-v3
        LAB_ARM=$arm LAB_ROUND=$iteration python3 -u "$root/scripts/lab/rotations.py"
        iteration=$((iteration+1))
    done
fi
defaults write "$domain" autoPaste -bool true
defaults write "$domain" selectedModel -string parakeet-v3
python3 -u "$root/scripts/lab/stalled-delivery.py"
