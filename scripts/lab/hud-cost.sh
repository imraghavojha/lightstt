#!/bin/bash
set -euo pipefail
[[ "$GITHUB_ACTIONS" == true && "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
cp Sources/LightTTS/Views/Popup/*.swift "$tmp"
echo 'import Foundation' > "$tmp/Trace.swift"
sed -n '/^enum LaunchTrace/,$p' Sources/LightTTS/LightTTSApp.swift >> "$tmp/Trace.swift"
python3 scripts/lab/hud_probe.py "$tmp"
src=Sources/LightTTSRuntime
swiftc -O -emit-module -emit-library -static -module-name LightTTSRuntime -emit-module-path "$tmp/LightTTSRuntime.swiftmodule"     "$src"/{Support/Diagnostics,Recording/RecordingContracts,Recording/MeterMotion,Shortcuts/ShortcutsContracts,Capture/InputHealth}.swift -o "$tmp/Runtime.a"
clang -O2 -fobjc-arc -c scripts/lab/resources.m -o "$tmp/resource.o"
swiftc -O -parse-as-library -I "$tmp" "$tmp"/*.swift Sources/LightTTS/Views/RecordingGlyph.swift     scripts/lab/HUDCost.swift "$tmp/Runtime.a" "$tmp/resource.o" -o "$tmp/HUD"
python3 - "$tmp/HUD" <<'PY'
import sys,subprocess,re
out=subprocess.run([sys.argv[1]],capture_output=True,timeout=610)
for line in out.stdout.splitlines():
    if re.fullmatch(rb"LAB hud\.(?:cost \[[0-9, ]+\]|checked 192)", line):
        print(line.decode(),flush=True)
assert out.returncode==0 and len(out.stdout.splitlines())==193
PY
