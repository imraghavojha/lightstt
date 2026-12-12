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
clang -O2 -c "$root/scripts/lab/heap.c" -o "$tmp/heap.o"
sed -i '' 's/^swift build -c "\$CONFIG"$/swift build -c "$CONFIG" -Xlinker "$LAB_HEAP"/' "$src/scripts/build-app.sh"
export LAB_HEAP="$tmp/heap.o"
clang -O2 -dynamiclib "$root/scripts/virtual/lifetime.c" -o "$tmp/counts.dylib"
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
    defaults write "$domain" selectedModel -string parakeet-v3
    python3 -u "$root/scripts/lab/rotations.py"
fi
defaults write "$domain" autoPaste -bool true
defaults write "$domain" selectedModel -string parakeet-v3
python3 -u "$root/scripts/lab/stalled-delivery.py"
