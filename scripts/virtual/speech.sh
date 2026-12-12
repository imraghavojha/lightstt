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
LIGHTTTS_APP_OUTPUT="$app" LIGHTTTS_TEST_ADHOC=1 scripts/build-app.sh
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
PYTHONPATH="$base/scripts/lab" python3 -u "$base/scripts/virtual/speech.py"
