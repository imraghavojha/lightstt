#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
app="$1/Receipt.app/Contents"
mkdir -p "$app/MacOS"
source=Tests/Hosted/VisibleText.swift
if [[ ${2:-} == --live ]]; then source=Tests/VirtualInput/LiveReceipt.swift; fi
swiftc -O -parse-as-library "$source"  -o "$app/MacOS/Receipt"
cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>test.lighttts.receipts</string>
<key>CFBundleName</key><string>LightTTS probe</string>
<key>CFBundleExecutable</key><string>Receipt</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PLIST
codesign --force --deep --sign - "$1/Receipt.app"
