#!/usr/bin/env bash
set -euo pipefail
test "$(uname -m)" = arm64
tmp=$(mktemp -d)
sourcefile=Sources/LightTTSRuntime/Insertion/PasteObservation.swift
sed 's/qos: .userInteractive/qos: .userInitiated/' "$sourcefile" > "$tmp/bounded.swift"
python3 - "$sourcefile" "$tmp/critical.swift" <<'PYTHON'
from pathlib import Path
import sys
s=Path(sys.argv[1]).read_text()
k='func confirmedReturnDeadline() async -> DispatchTime? {'
assert s.count(k)==1
Path(sys.argv[2]).write_text(s.replace(k,k+"""
        let info = ProcessInfo.processInfo
        let token = info.beginActivity(options:[.latencyCritical,.userInitiatedAllowingIdleSystemSleep],reason:"Verify active send")
        defer { info.endActivity(token) }"""))
PYTHON
cp "$sourcefile" "$tmp/interactive.swift"
for option in interactive critical bounded; do
    swiftc -O -parse-as-library "$tmp/$option.swift" scripts/lab/ReturnBudget.swift -o "$tmp/$option"
done
status=0
for option in interactive critical bounded; do
    echo "$option"
    "$tmp/$option" || status=1
done
exit "$status"
