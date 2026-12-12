#!/bin/bash
set -euo pipefail
[[ $GITHUB_ACTIONS == true && $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
root=$PWD
app="$tmp/Target.app/Contents"
mkdir -p "$app/MacOS"
swiftc -O -parse-as-library -module-name LightTTSRuntime -emit-module -emit-library \
  $(find Sources/LightTTSRuntime -name '*.swift') \
  -emit-module-path "$tmp/LightTTSRuntime.swiftmodule" -o "$tmp/libLightTTSRuntime.dylib"
swiftc -O -parse-as-library -L "$tmp" -I "$tmp" -lLightTTSRuntime -Xlinker -rpath -Xlinker "$tmp" \
    Sources/LightTTS/Platform/macOS/Insertion/*.swift Sources/LightTTS/FocusTarget.swift \
    Tests/Hosted/FocusChanges.swift -o "$tmp/Publisher"
cp "$tmp/Publisher" "$app/MacOS/Receiver"
cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>test.lighttts.focus</string>
<key>CFBundleExecutable</key><string>Receiver</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PLIST
codesign --force --deep --sign - "$tmp/Target.app"
cd "$tmp"
PYTHONPATH="$root/scripts/lab" VIRTUAL_RUNNER=yes python3 - <<'PY'
from receiver import Receiver
import subprocess
def start(*args):
    peer=object.__new__(Receiver)
    peer.process=subprocess.Popen(args,stdin=subprocess.PIPE,stdout=subprocess.PIPE,
                                  stderr=subprocess.DEVNULL,bufsize=0)
    peer.pid=peer.expect("online")
    assert peer.pid==peer.process.pid
    return peer
a=start("./Target.app/Contents/MacOS/Receiver")
b=start("./Publisher",str(a.pid))
try:
    count=[0]*8
    for trial in range(6):
        for m in range(8):
            mode=(trial*3+m)%8
            for step,destination in enumerate([a,b,a,b,a],1):
                value=10*step+mode
                try: assert destination.expect("ack",bytes([value]))==value
                except Exception:
                    print("LAB focus.fault",[trial,mode,step],flush=True)
                    raise
            count[mode]+=1
    a.close()
    b.close()
    assert count==[6]*8
    print("LAB focus.verified",count)
finally:
    for p in (a,b):
        if p.process.poll() is None:
            p.process.kill()
            p.process.wait()
PY
