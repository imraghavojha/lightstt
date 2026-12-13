#!/bin/bash
set -euo pipefail
ports=(Sources/LightTTS/MediaPauseSession.swift Sources/LightTTS/Playback/{PlayerPermission,PlaybackTrace,IndependentPlayers}.swift
       Sources/LightTTSRuntime/{Recording/RecordingContracts,Shortcuts/ShortcutsContracts,Support/Diagnostics,Support/TraceEvent}.swift)
if [[ ${1:-} == --check-ports ]]; then
    swiftc -typecheck "${ports[@]}"
    exit
fi
[[ "$GITHUB_ACTIONS" == true && "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
# Only fixture identifiers can be discovered or addressed. No Automation prompts.
sed -e '/^import LightTTSRuntime/d' -e 's/com\.apple\.Music/test.lighttts.solo/g' \
    -e 's/com\.spotify\.client/test.lighttts.ensemble/g' \
    Sources/LightTTS/Platform/macOS/Audio/SystemPlayerController.swift > "$tmp/Adapter.swift"
if [[ ${1:-} == --local || ${1:-} == --port ]]; then
    clang -O2 -DLOCAL_SENDER -c -fobjc-arc scripts/players/Player.m -o "$tmp/Player.o"
    flags=(-D LOCAL_SENDER)
    if [[ ${1:-} == --port ]]; then
        flags+=(-D LOCAL_PORT)
        python3 - "$tmp/Adapter.swift" <<'PY3'
from pathlib import Path
import sys
p=Path(sys.argv[1])
s=p.read_text()
anchor="        let target = NSAppleEventDescriptor(processIdentifier: pid)"
assert s.count(anchor)==1
s=s.replace(anchor, "        AddressLookup.interrupt?(eventID, intent, bundle(player))\n"+anchor)
# Simulate the distributed observer posting during the final command closure,
# after the last remote state and item query have already returned.
pause="                guard intent.claimPause(player) else { return false }"
play="                tracks.removeValue(forKey: player)"
assert s.count(pause)==1 and s.count(play)==1
s=s.replace(pause, '                AddressLookup.interrupt?("Hold", intent, bundle(player))\n'+pause)
p.write_text(s.replace(play, play+'\n                AddressLookup.interrupt?("Give", intent, bundle(player))'))
PY3
    fi
    swiftc -O -parse-as-library "${flags[@]}" -import-objc-header scripts/players/Local.h "$tmp/Player.o" \
        "${ports[@]}" \
        Sources/LightTTS/Platform/macOS/Audio/PlayerIdentity.swift "$tmp/Adapter.swift" scripts/players/Observe.swift -o "$tmp/Player"
else
swiftc -O -parse-as-library "${ports[@]}" \
    Sources/LightTTS/Platform/macOS/Audio/PlayerIdentity.swift "$tmp/Adapter.swift" scripts/players/Observe.swift -o "$tmp/Observe"
clang -O2 -framework AppKit -fobjc-arc scripts/players/Player.m -o "$tmp/Player"
fi
for id in solo ensemble; do
    app="$tmp/$id.app/Contents"
    mkdir -p "$app/MacOS"
    cp "$tmp/Player" "$app/MacOS/Player"
    cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>test.lighttts.$id</string>
<key>CFBundleExecutable</key><string>Player</string>
<key>CFBundleName</key><string>Lab $id</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
    codesign --force --sign - "$tmp/$id.app"
done
if [[ ${1:-} == --local || ${1:-} == --port ]]; then
    python3 - "$tmp/solo.app/Contents/MacOS/Player" "$tmp/ensemble.app/Contents/MacOS/Player" <<'PY'
import subprocess, sys, re
status=[]
for executable in sys.argv[1:]:
    out=subprocess.run([executable],capture_output=True,timeout=50)
    for line in out.stdout.splitlines():
        if re.fullmatch(rb'LAB player\.[a-z]+ \[[0-9, -]+\]',line):
            print(line.decode(),flush=True)
    status.append(out.returncode)
assert status==[0,0], f'local comparison {status}'
PY
    exit
fi
app="$tmp/Observer.app/Contents"
mkdir -p "$app/MacOS"
cp "$tmp/Observe" "$app/MacOS/Observe"
cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>test.lighttts.playerstudy</string>
<key>CFBundleExecutable</key><string>Observe</string>
<key>CFBundleName</key><string>Lab observer</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSAppleEventsUsageDescription</key><string>Check silent test player behavior.</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$tmp/Observer.app"
python3 - "$app/MacOS/Observe" "$tmp/solo.app/Contents/MacOS/Player" "$tmp/ensemble.app/Contents/MacOS/Player" <<'PY'
import subprocess, sys, re
out=subprocess.run(sys.argv[1:],capture_output=True,timeout=75)
for line in out.stdout.splitlines():
    if re.fullmatch(rb'LAB player\.[a-z]+ \[[0-9, -]+\]',line):
        print(line.decode(),flush=True)
assert out.returncode==0, f'player state comparison {out.returncode}'
PY
