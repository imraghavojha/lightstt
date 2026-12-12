#!/bin/bash
# A packaged release, with the actual shortcut monitor, audio device,
# model store, history and delivery. No file-capture or app test mode.
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
[[ "$(sysctl -n hw.model)" == VirtualMac* ]]
base="$PWD"
tmp="$RUNNER_TEMP/utterance"
test -s "$tmp/signal.pcm"
scripts/lab/receiver.sh "$tmp" --live
VIRTUAL_RUNNER=yes "$tmp/Receipt.app/Contents/MacOS/Receipt" --preflight
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
base_sha=6090f82c45e584e778ac696627fb43e2e1238eeb
src="$tmp/source"
git worktree add --detach "$src" "$base_sha"
for name in main trial; do
    rev="$base_sha"
    if [[ "$name" == trial ]]; then rev=HEAD; fi
    echo "$name $(git rev-parse "$rev")"
    for path in Package.swift Package.resolved; do
        git show "$rev:$path" | cmp "$src/$path" -
    done
    mv "$src/Sources" "$tmp/used-$name"
    git archive "$rev" Sources | tar -xC "$src"
    if [[ -f "$src/Sources/LightTTSEngine/main.swift" ]]; then
        mv "$src/Sources/LightTTSEngine/main.swift" "$src/Sources/LightTTSEngine/Helper.swift"
    fi
    find "$src/Sources" -name '*.swift' -exec touch {} +
    app="$tmp/$name.app"
    LIGHTTTS_APP_OUTPUT="$app" LIGHTTTS_TEST_ADHOC=1 "$src/scripts/build-app.sh"
    codesign --verify --deep --strict "$app"
done
configure() {
domain=com.lighttts.app
mkdir "$1/history"
defaults write "$domain" historyFolder "$1/history"
defaults write "$domain" autoPaste -bool true
defaults write "$domain" restoreClipboard -bool true
defaults write "$domain" sendOnShift -bool false
defaults write "$domain" closeAfterTranscription -bool true
defaults write "$domain" keepModelLoaded -bool true
defaults write "$domain" pushShortcutEnabled -bool true
defaults write "$domain" soundEffects -string Off
defaults write "$domain" recordingSound -string None
defaults write "$domain" increaseMicVolume -bool false
defaults write "$domain" inputDeviceUID -string org.lighttts.ci.signal.5
}
n=0
failed=0
for name in main trial trial main trial main main trial; do
    n=$((n+1))
    slot="$tmp/$name$n"
    mkdir "$slot"
    ln -s "$tmp/$name.app" "$slot/LightTTS.app"
    for item in signal.pcm resources.dylib Receipt.app; do
        ln -s "$tmp/$item" "$slot/$item"
    done
    configure "$slot"
    if ! (cd "$slot"; MIC_CASE="$name$n" PYTHONPATH="$base/scripts/lab" python3 -u "$base/scripts/virtual/speech.py"); then
        echo "Release $name $n failed"
        failed=$((failed+1))
    fi
done
test "$failed" = 0
