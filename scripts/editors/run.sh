#!/bin/bash
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
root="$PWD/scripts/editors"
focus=Sources/LightTTS/FocusTarget.swift
if [[ ${EDITOR_TRACE:-0} == 1 ]]; then
    focus="$tmp/FocusTarget.swift"
    python3 "$root/instrument.py" "$focus"
fi
if [[ -n ${EDITOR_MISS:-} ]]; then
    python3 "$root/fault.py" "$focus" "$tmp/Fault.swift" "$EDITOR_MISS"
    focus="$tmp/Fault.swift"
fi
swiftc -O -parse-as-library -module-name LightTTSRuntime -emit-module -emit-library   $(find Sources/LightTTSRuntime -name '*.swift')   -emit-module-path "$tmp/LightTTSRuntime.swiftmodule" -o "$tmp/libLightTTSRuntime.dylib"
swiftc -O -parse-as-library -L "$tmp" -I "$tmp" -lLightTTSRuntime -Xlinker -rpath -Xlinker "$tmp"   Sources/LightTTS/Platform/macOS/Insertion/*.swift "$focus"   "$root/Fixtures.swift" "$root/Publisher.swift" -o "$tmp/Publisher"
cd "$tmp"
if [[ $1 == web ]]; then
    app="Page.app/Contents"
    mkdir -p "$app/MacOS"
    swiftc -O -parse-as-library "$root/Fixtures.swift" "$root/ScriptEditor.swift" -o "$app/MacOS/Page"
    cat >"$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>test.lighttts.webeditor</string>
<key>CFBundleExecutable</key><string>Page</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PLIST
    codesign --force --sign - Page.app
fi
python3 -u "$root/run.py" "$1" "$root/input.html"
