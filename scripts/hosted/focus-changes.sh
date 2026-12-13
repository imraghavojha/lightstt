#!/bin/bash
set -euo pipefail
[[ $GITHUB_ACTIONS == true && $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
root=$PWD
export PYTHONPATH="$root/scripts/lab"
app="$tmp/Target.app/Contents"
mkdir -p "$app/MacOS"
swiftc -O -parse-as-library -module-name LightTTSRuntime -emit-module -emit-library \
  $(find Sources/LightTTSRuntime -name '*.swift') \
  -emit-module-path "$tmp/LightTTSRuntime.swiftmodule" -o "$tmp/libLightTTSRuntime.dylib"
python3 - "$tmp" <<'PATCH'
import pathlib,sys,shutil,os
app=pathlib.Path("Sources/LightTTS")
out=pathlib.Path(sys.argv[1])
shutil.copytree(app/"Platform/macOS/Insertion",out/"Insertion")
shutil.copy(app/"FocusTarget.swift",out)
def inject(path, anchor, is_paste):
    data=path.read_text()
    assert data.count(anchor)==1
    path.write_text(data.replace(anchor,'FocusChanges.interrupt(pasting:'+is_paste+')\n        '+anchor))
inject(out/"FocusTarget.swift",'// Clipboard publication can call out','true')
inject(out/"Insertion/ClipboardSession.swift",'let current = try Self.capture(board, restore: false)','false')
if os.environ.get("TARGET_RACE") == "1":
    p=out/"FocusTarget.swift"
    data=p.read_text()
    # In the ordinary suite no fault hooks are installed at these last instructions.
    for tag,edge in [('guard unchanged, frontmostPID()',0),('keyDown.post',1),('for event in [down, up]',2)]:
        assert data.count(tag)==1
        data=data.replace(tag,'FocusChanges.interleave('+str(edge)+')\n            '+tag)
    p.write_text(data)
# Only count milestones in this isolated publisher. Never output its stderr.
def record(file, anchor, expression):
    p=out/file
    data=p.read_text()
    assert data.count(anchor)==1, anchor
    p.write_text(data.replace(anchor,expression+anchor))
record("FocusTarget.swift","let attempt = receipt?.attempt",'fputs(before == nil ? "FOCUS absent\\n" : "FOCUS before\\n", stderr); ')
record("FocusTarget.swift","guard let element, ticket.current", 'fputs("FOCUS read\\n", stderr); ')
record("Insertion/AccessibilityReadback.swift","let matches = before.observes", 'fputs("FOCUS after\\n", stderr); ')
record("Insertion/AccessibilityReadback.swift","var range = CFRange(location:",'fputs("FOCUS selected\\n",stderr); ')
record("Insertion/AccessibilityReadback.swift","received = true", 'fputs("FOCUS returned\\n",stderr); ')
record("Insertion/AccessibilityReadback.swift","if matches {", 'if matches { fputs("FOCUS exact\\n",stderr) }; ')
if os.environ.get("TARGET_RACE") == "1":
    for flag,anchor in [
        ("read","guard let element, ticket.current"),
        ("live","let active = hasLiveFocus()"),
        ("post","keyUp.postToPid(pid)"),
        ("lost","if moved { throw FocusError.focusLostAfterPost }\n    }"),
        ("deadline","guard let deadline = await receipt?.confirmedReturnDeadline()"),
        ("current", "try requireSafeFocus()\n        guard isCurrent()"),
        ("send","guard hasLiveFocus() else"),
        ("final","guard DispatchTime.now() < deadline")
    ]:
        expr = 'fputs("FOCUS '+flag+'\\n", stderr); fputs("STAGE '+flag+' \\(DispatchTime.now().uptimeNanoseconds)\\n",stderr); '
        if flag == "read":
            expr = expr.split("; ", 1)[1]
        if flag == "lost":
            expr = 'if moved { '+expr+' }; '
        record("FocusTarget.swift",anchor,expr)
    record("Insertion/AccessibilityReadback.swift","received = true",'fputs("STAGE received \\(DispatchTime.now().uptimeNanoseconds)\\n", stderr); ')
PATCH
if [[ -n ${EDITOR_MISS:-} ]]; then
    python3 "$root/scripts/editors/fault.py" "$tmp/FocusTarget.swift" "$tmp/FocusTarget.swift" "$EDITOR_MISS"
fi
swiftc -O -parse-as-library -L "$tmp" -I "$tmp" -lLightTTSRuntime -Xlinker -rpath -Xlinker "$tmp" \
    "$tmp"/Insertion/*.swift "$tmp/FocusTarget.swift" \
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
if [[ ${TARGET_RACE:-} == 1 ]]; then
    cp -R "$tmp/Target.app" "$tmp/Other.app"
    /usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier test.lighttts.other' "$tmp/Other.app/Contents/Info.plist"
    codesign --force --deep --sign - "$tmp/Other.app"
    cd "$tmp"
    if [[ ${TARGET_SAFETY:-} == 1 ]]; then
        VIRTUAL_RUNNER=yes python3 -u "$root/scripts/hosted/target_safety.py"
    else
        VIRTUAL_RUNNER=yes python3 -u "$root/scripts/hosted/target_race.py"
    fi
    exit
fi
cd "$tmp"
VIRTUAL_RUNNER=yes python3 - <<'PY'
from receiver import Receiver
import os,re,subprocess,tempfile
from pathlib import Path
log=tempfile.TemporaryFile()
def start(*args):
    peer=object.__new__(Receiver)
    peer.process=subprocess.Popen(args,stdin=subprocess.PIPE,stdout=subprocess.PIPE,
                                  stderr=log,bufsize=0)
    peer.pid=peer.expect("online")
    assert peer.pid==peer.process.pid
    return peer
a=start("./Target.app/Contents/MacOS/Receiver")
b=start("./Publisher",str(a.pid))
try:
    count=[0]*16
    for trial in range(6):
        for mode in [11,12,13,14,15] + [(trial*3+m)%11 for m in range(11)]:
            for step,destination in enumerate([a,b,a,b,a],1):
                value=16*step+mode
                try:
                    command=bytes([value])
                    if step==4 and mode>=12:
                        Path("moved").unlink(missing_ok=True)
                        assert b.expect("pivot",command)==mode
                        assert a.expect("ack",bytes([96+mode]))==96+mode
                        Path("moved").touch()
                        command=None
                    assert destination.expect("ack",command)==value
                except Exception:
                    log.seek(0)
                    markers = re.findall(rb"FOCUS ([a-z]+)\n",log.read())
                    print("LAB focus.stages",[markers.count(t) for t in (b"before", b"absent", b"read", b"after", b"selected", b"returned", b"exact")],flush=True)
                    print("LAB focus.fault",[trial,mode,step],flush=True)
                    if step==4:
                        # A real publisher fault must still fail even when the host
                        # received every byte. Check for stray events independently.
                        assert a.expect("ack",bytes([80+mode]))==80+mode
                        print("LAB focus.host",[trial,mode,1],flush=True)
                    raise
            count[mode]+=1
    for p in (a,b):
        p.process.stdin.write(bytes([255]))
        assert p.process.wait(timeout=10)==0
    if os.environ.get("EDITOR_MISS"):
        log.seek(0)
        n=log.read().count(b"FAULT injected")
        print("LAB focus.injected",n)
        assert n==96
    assert count==[6]*16
    print("LAB focus.verified",count)
finally:
    for p in (a,b):
        if p.process.poll() is None:
            p.process.kill()
            p.process.wait()
PY
