#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
root=$PWD
python3 - <<'CHECK'
import re,subprocess,os
env=dict(os.environ,MANPAGER="cat")
for cmd in [["man","malloc"],["man","malloc_history"],["man","MallocStackLogging"]]:
    proc=subprocess.run(cmd,env=env,capture_output=True)
    print(cmd[-1],proc.returncode,sorted(set(re.findall(r"Malloc[A-Z][a-zA-Z]+",re.sub(r".\x08","",proc.stdout.decode(errors="ignore"))))))
CHECK
tmp=$(mktemp -d)
src="$tmp/source"
mkdir -p "$src"
git archive HEAD Sources Tests Package.swift Package.resolved |tar -xC "$src"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
python3 scripts/startup/experiment.py "$src"
swift build -c release --product LightTTS --package-path "$src"
bin=$(swift build -c release --show-bin-path --package-path "$src")
app="$tmp/Run.app/Contents"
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
codesign --force --deep --sign - "$tmp/Run.app"
cd "$tmp"
PYTHONPATH="$root/scripts/lab" python3 -u "$root/scripts/startup/experiment.py"
