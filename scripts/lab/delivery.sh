#!/bin/bash
# Two kinds of evidence: publication in a different process, then actual AppKit
# paste actions in three different receiver bundles. No synthesized input.
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
swiftc -O -parse-as-library -module-name LightTTSRuntime -emit-module -emit-library \
  $(find Sources/LightTTSRuntime -name '*.swift') \
  -emit-module-path "$tmp/LightTTSRuntime.swiftmodule" -o "$tmp/libLightTTSRuntime.dylib"
swiftc -O -parse-as-library -L "$tmp" -I "$tmp" -lLightTTSRuntime -Xlinker -rpath -Xlinker "$tmp" \
  Sources/LightTTS/Platform/macOS/Insertion/*.swift Sources/LightTTS/FocusTarget.swift \
  Tests/Hosted/PasteExercise.swift -o "$tmp/Publisher"
for kind in field plain rich; do
    app="$tmp/$kind.app/Contents"
    mkdir -p "$app/MacOS"
    cp "$tmp/Publisher" "$app/MacOS/Receiver"
    cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>test.lighttts.$kind</string>
<key>CFBundleName</key><string>LightTTS $kind</string>
<key>CFBundleExecutable</key><string>Receiver</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PLIST
    python3 - "$app/MacOS/Receiver" "$kind" "$tmp/Publisher" <<'PY'
import json, re, subprocess, sys
out = subprocess.run(sys.argv[1:], timeout=75, capture_output=True)
facts = {}
for line in out.stdout.splitlines():
    if re.fullmatch(rb'LAB paste\.[a-z]+ [\[\]0-9,]+', line):
        print(line.decode(), flush=True)
        _, key, value = line.decode().split()
        facts[key] = json.loads(value)
assert out.returncode == 0, f'paste experiment status {out.returncode}'
assert facts['paste.'+sys.argv[2]] == ([4,12] if sys.argv[2]=='field' else [5,15])
PY
done
