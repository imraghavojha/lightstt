#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
for variant in old new; do
rev=HEAD
if [[ $variant == old ]]; then rev=27da1ef; fi
src="$tmp/$variant-work"
mkdir -p "$src"
git archive "$rev" Sources Tests Package.swift Package.resolved |tar -xC "$src"
python3 scripts/config/run.py "$src" "$variant"
swift build -c release --product LightTTS --package-path "$src"
bin=$(swift build -c release --show-bin-path --package-path "$src")
app="$tmp/$variant.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
cp "$bin/LightTTS" "$app/MacOS/"
cp -R "$bin"/*.bundle "$app/Resources/"
cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>test.lighttts.section</string>
<key>CFBundleName</key><string>LightTTS probe</string>
<key>CFBundleExecutable</key><string>LightTTS</string>
<key>LSUIElement</key><true/>
<key>NSMicrophoneUsageDescription</key><string>CI</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PLIST
codesign --force --deep --sign - "$tmp/$variant.app"
done
cd "$tmp"
PYTHONPATH="$root/scripts/lab" python3 -u "$root/scripts/config/run.py"
