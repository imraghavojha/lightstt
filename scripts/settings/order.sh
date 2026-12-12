#!/bin/bash
set -euo pipefail
[[ "$GITHUB_ACTIONS" == true && "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
[[ "$(sysctl -n hw.model)" == VirtualMac* ]]
tmp=$(mktemp -d)
app="$tmp/Control.app"
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Order</string>
<key>CFBundleIdentifier</key><string>com.lighttts.test.order</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
swiftc -O -parse-as-library scripts/settings/Order.swift -o "$app/Contents/MacOS/Order"
codesign --force --sign - "$app"
"$app/Contents/MacOS/Order" "$@" 2>/dev/null
