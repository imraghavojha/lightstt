#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
git archive HEAD Sources Tests Package.swift Package.resolved | tar -xC "$tmp"
python3 scripts/hosted/spaces.py "$tmp"
app="$tmp/Spaces.app/Contents"
mkdir -p "$app/MacOS"
swiftc -O -parse-as-library Tests/Hosted/SpaceReceiver.swift -o "$app/MacOS/Receiver"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>test.lighttts.spaces</string>
<key>CFBundleName</key><string>Space receiver</string>
<key>CFBundleExecutable</key><string>Receiver</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PLIST
swift build -c release --product LightTTS --package-path "$tmp"
bin="$(swift build -c release --show-bin-path --package-path "$tmp")"
python3 scripts/hosted/spaces.py "$tmp" "$bin/LightTTS"
