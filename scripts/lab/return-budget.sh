#!/usr/bin/env bash
set -euo pipefail
test "$(uname -m)" = arm64
tmp=$(mktemp -d)
sourcefile=Sources/LightTTSRuntime/Insertion/PasteObservation.swift
git show b73581e:"$sourcefile" >"$tmp/Control.swift"
swiftc -O -parse-as-library "$tmp/Control.swift" scripts/lab/ReturnBudget.swift -o "$tmp/control"
swiftc -O -parse-as-library "$sourcefile" scripts/lab/ReturnBudget.swift -o "$tmp/strict"
status=0
for variant in control strict; do
    echo "$variant"
    "$tmp/$variant" || status=1
done
exit "$status"
