#!/usr/bin/env bash
set -euo pipefail
[[ $GITHUB_ACTIONS == true && $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
root=$PWD
swiftc -O -parse-as-library scripts/semantics/Editor.swift -o "$tmp/Probe"
cd "$tmp"
mkdir -p Control.app/Contents/MacOS
cp Probe Control.app/Contents/MacOS/Editor
cat >Control.app/Contents/Info.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>test.lighttts.editproof</string>
<key>CFBundleExecutable</key><string>Editor</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PLIST
codesign --force --deep --sign - Control.app
PYTHONPATH="$root/scripts/lab" EDIT_GUEST="VirtualMac" python3 -u "$root/scripts/semantics/plan.py"
