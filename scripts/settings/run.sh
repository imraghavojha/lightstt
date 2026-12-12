#!/bin/bash
set -euo pipefail
[[ "$GITHUB_ACTIONS" == true && "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
[[ "$(sysctl -n hw.model)" == VirtualMac* ]]
# The release helper uses SpeechAnalyzer behind a runtime availability check.
# Select a compatible installed SDK for this process even on the older OS image.
if (( $(xcrun --sdk macosx --show-sdk-version | cut -d. -f1) < 26 )); then
    for toolchain in /Applications/Xcode_26*.app/Contents/Developer; do
        [[ -d $toolchain ]] || continue
        export DEVELOPER_DIR="$toolchain"
        if (( $(xcrun --sdk macosx --show-sdk-version | cut -d. -f1) >= 26 )); then break; fi
    done
fi
xcodebuild -version
(( $(xcrun --sdk macosx --show-sdk-version | cut -d. -f1) >= 26 ))
tmp=$(mktemp -d)
git archive HEAD Sources Tests Package.swift Package.resolved scripts/build-app.sh | tar -xC "$tmp"
python3 scripts/settings/control.py "$tmp"
app="$tmp/Settings.app"
LIGHTTTS_APP_OUTPUT="$app" LIGHTTTS_TEST_ADHOC=1 "$tmp/scripts/build-app.sh"
/usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier com.lighttts.test.settings' "$app/Contents/Info.plist"
codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"
control="$tmp/Control.app"
mkdir -p "$control/Contents/MacOS"
cp "$app/Contents/Info.plist" "$control/Contents/"
/usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier com.lighttts.test.control' "$control/Contents/Info.plist"
swiftc -O -parse-as-library scripts/settings/Control.swift -o "$control/Contents/MacOS/LightTTS"
codesign --force --deep --sign - "$control"
args=(--observe "$app/Contents/MacOS/LightTTS" "$control/Contents/MacOS/LightTTS")
failed=0
if [[ "${SETTINGS_MODE:-both}" != raw ]]; then
    echo "Passive restoration and explicit menu activation"
    python3 scripts/settings/control.py "${args[@]}" --passive || failed=1
fi
if [[ "${SETTINGS_MODE:-both}" != passive ]]; then
    echo "Raw NSApp.unhide activation"
    python3 scripts/settings/control.py "${args[@]}" || failed=1
fi
exit "$failed"
