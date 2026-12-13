#!/bin/bash
# A packaged release, with the actual shortcut monitor, audio device,
# model store, history and delivery. No file-capture or app test mode.
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
[[ "$(sysctl -n hw.model)" == VirtualMac* ]]
base="$PWD"
tmp="$RUNNER_TEMP/utterance"
test -s "$tmp/signal.pcm"
swiftc Tests/VirtualInput/ReadFixture.swift -o "$tmp/driver-report"
"$tmp/driver-report"
scripts/lab/receiver.sh "$tmp" --live
VIRTUAL_RUNNER=yes "$tmp/Receipt.app/Contents/MacOS/Receipt" --preflight
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m scripts/virtual/lifetime.c -o "$tmp/resources.dylib"
app="$tmp/LightTTS.app"
if [[ ${SOAK_SOURCE:-} == 1 ]]; then
    # Explicit instrumentation for the optional packet audit only.
    export SUSTAINED_PCM="$tmp/signal.pcm"
    src=$(mktemp -d)
    git archive HEAD | tar -x -C "$src"
    cp Tests/Hosted/SourceCheck.swift "$src/Sources/LightTTS/"
    LIGHTTTS_APP_OUTPUT="$app" LIGHTTTS_TEST_ADHOC=1 "$src/scripts/build-app.sh" -Xswiftc -DLIGHTTTS_SOURCE_AUDIT
else
    LIGHTTTS_APP_OUTPUT="$app" LIGHTTTS_TEST_ADHOC=1 scripts/build-app.sh
fi
codesign --verify --deep --strict "$app"
domain=com.lighttts.app
mkdir "$tmp/history"
defaults write "$domain" historyFolder "$tmp/history"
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
cd "$tmp"
case "${LIGHTTTS_SOAK:-}" in
    "") count=10 ;;
    yes) count=720 ;;
    extended) count=1500 ;;
    *) exit 64 ;;
esac
PYTHONPATH="$base/scripts/lab" python3 -u "$base/scripts/virtual/speech.py" | tee "$tmp/measurements.log"
python3 "$base/scripts/lab/soak_test.py" "$tmp/measurements.log" "$count"
python3 "$base/scripts/lab/soak.py" --count "$count" "$tmp/measurements.log" >> "$GITHUB_STEP_SUMMARY"
