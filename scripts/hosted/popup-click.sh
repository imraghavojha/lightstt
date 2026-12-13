#!/bin/bash
set -euo pipefail
[[ "$GITHUB_ACTIONS" == true && "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
cp Sources/LightTTS/Views/Popup/*.swift "$tmp"
echo 'import Foundation' > "$tmp/Trace.swift"
sed -n '/^enum LaunchTrace/,$p' Sources/LightTTS/LightTTSApp.swift >> "$tmp/Trace.swift"
echo "extension PopupPresenter { var view: RecordingHUDView { hud! } }" >> "$tmp/PopupPresenter.swift"
src=Sources/LightTTSRuntime
swiftc -O -emit-module -emit-library -static -module-name LightTTSRuntime -emit-module-path "$tmp/LightTTSRuntime.swiftmodule"     "$src"/{Support/Diagnostics,Support/TraceEvent,Recording/RecordingContracts,Recording/MeterMotion,Shortcuts/ShortcutsContracts,Capture/InputHealth}.swift -o "$tmp/Runtime.a"
clang -O2 -fobjc-arc -c scripts/lab/resources.m -o "$tmp/resource.o"
swiftc -O -parse-as-library -I "$tmp" "$tmp"/*.swift Sources/LightTTS/Views/RecordingGlyph.swift     Tests/Hosted/PopupClicks.swift "$tmp/Runtime.a" "$tmp/resource.o" -o "$tmp/HUD"
"$tmp/HUD"
