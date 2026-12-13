#!/bin/bash
# Two kinds of evidence: publication in a different process, then actual AppKit
# paste actions and the native event-posting path in three receiver bundles.
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
swiftc -O -parse-as-library -module-name LightTTSRuntime -emit-module -emit-library \
  $(find Sources/LightTTSRuntime -name '*.swift') \
  -emit-module-path "$tmp/LightTTSRuntime.swiftmodule" -o "$tmp/libLightTTSRuntime.dylib"
target=Sources/LightTTS/FocusTarget.swift
if [[ ${LAB_NO_RANGE:-} == 1 ]]; then
    [[ $(sysctl -n hw.model) == VirtualMac* ]]
    python3 - "$target" "$tmp/FocusTarget.swift" <<'PY'
import sys
from pathlib import Path
code = Path(sys.argv[1]).read_text()
anchor = "stopDisposition == .editable ? element.flatMap(AccessibilityReadback.snapshot) : nil"
assert code.count(anchor) == 1
Path(sys.argv[2]).write_text(code.replace(anchor, "Optional<PasteReadback>.none"))
PY
    target="$tmp/FocusTarget.swift"
fi
swiftc -O -parse-as-library -L "$tmp" -I "$tmp" -lLightTTSRuntime -Xlinker -rpath -Xlinker "$tmp" \
  Sources/LightTTS/Platform/macOS/Insertion/*.swift "$target" \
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
    if [[ ${LAB_NO_RANGE:-} == 1 ]]; then
        if [[ $kind == plain ]]; then
            python3 scripts/hosted/no_range.py "$app/MacOS/Receiver" "$kind" "$tmp/Publisher"
        fi
        continue
    fi
    if [[ "$kind" = plain && ${SEND_TRIALS:-0} == 1 ]]; then
        python3 -u scripts/hosted/return_trials.py "$app/MacOS/Receiver" "$kind" "$tmp/Publisher"
    fi
    modes=(action keys)
    if [[ "$kind" = plain ]]; then modes+=(drop corrupt late); fi
    if [[ "$kind" = plain ]]; then modes+=(sendnormal sendlate sendlater senddrop sendcorrupt sendcancel sendslow); fi
    for mode in "${modes[@]}"; do
    LAB_PASTE="$mode" python3 - "$app/MacOS/Receiver" "$kind" "$tmp/Publisher" <<'PY'
import json, re, subprocess, sys, os
out = subprocess.run(sys.argv[1:], timeout=75, capture_output=True)
facts = {}
evidence = []
for line in out.stdout.splitlines():
    if re.fullmatch(rb'LAB paste\.[a-z]+ [\[\]0-9,]+', line):
        print(line.decode(), flush=True)
        _, key, value = line.decode().split()
        facts[key] = json.loads(value)
        if key == 'paste.evidence':
            evidence.append(json.loads(value))
assert out.returncode == 0, f'paste experiment status {out.returncode}'
n = 4 if sys.argv[2]=='field' else 5
mode = os.environ['LAB_PASTE']
if mode.startswith('send'):
    valid = int(mode in ('sendnormal','sendlate','sendlater'))
    observed = int(mode not in ('senddrop','sendcorrupt'))
    assert facts['paste.return'] == [1,valid,valid]
    assert evidence == [[0,1,observed,1-observed,1]]
elif mode in ('drop', 'corrupt'):
    assert facts['paste.' + mode] == 1 and evidence == [[0,1,0,1,1]]
elif mode == 'late':
    assert facts['paste.keysplain'] == [1,2] and evidence == [[0,1,1,0,1]]
elif mode=='action':
    assert facts['paste.'+sys.argv[2]] == [n,n*3]
else:
    assert facts['paste.keys'+sys.argv[2]] == [n,n*2]
    assert len(evidence)==n
    assert all(post==1 and seen+unconfirmed==1 and restored==1 for _,post,seen,unconfirmed,restored in evidence)
PY
    done
done
if [[ ${LAB_NO_RANGE:-} == 1 ]]; then exit 0; fi
LAB_PASTE=queued python3 - "$tmp/plain.app/Contents/MacOS/Receiver" plain "$tmp/Publisher" <<'PY'
import json, os, re, subprocess, sys
failures = []
for mode, count in [("senddeferred", 1), ("burst", 2)]:
    out = subprocess.run(sys.argv[1:], env=dict(os.environ, LAB_PASTE=mode), timeout=20, capture_output=True)
    seen = {}
    for line in out.stdout.splitlines():
        if re.fullmatch(rb'LAB paste\.[a-z]+ [\[\]0-9, ]+',line):
            print(line.decode(),flush=True)
            _, key, value = line.decode().split(maxsplit=2)
            seen[key] = json.loads(value)
    if (out.returncode or seen.get("paste.queued") != [count,count,0,1,1,0]
            or seen.get("paste.evidence") != [0,count,count,0,1]):
        failures.append(mode)
assert not failures, failures
PY
