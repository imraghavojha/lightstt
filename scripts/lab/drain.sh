#!/bin/bash
set -euo pipefail
[[ $(uname -m) == arm64 && $(uname -s) == Darwin ]]
tmp=$(mktemp -d)
source_path=Sources/LightTTS/Platform/macOS/Capture/MicrophoneStream.swift
{
  printf '%s\n' 'import AVFoundation' 'import Accelerate'
  git cat-file blob 4bbe65497b11aa44f822bf186cc961455a95dd7c |sed -n '/^final class MicrophoneStream {/,$p' |sed 's/MicrophoneStream/FrozenStream/g'
} > "$tmp/Frozen.swift"
grep -q 'final class FrozenStream' "$tmp/Frozen.swift"

# Require the original short read to fail the same oracle, for sample
# corruption rather than a compiler error, signal or invalid reference.
git cat-file blob 4bbe65497b11aa44f822bf186cc961455a95dd7c > "$tmp/stream.swift"
for arm in control candidate; do
    if [[ $arm == control ]]; then echo "LAB drain.arm [0]"; else echo "LAB drain.arm [1]"; fi
    if [[ $arm == candidate ]]; then cp "$source_path" "$tmp/stream.swift"; fi
    swiftc -O -parse-as-library "$tmp/stream.swift" scripts/lab/DrainCost.swift -o "$tmp/time"
    "$tmp/time"
    swiftc -O -parse-as-library "$tmp/stream.swift" "$tmp/Frozen.swift" scripts/lab/Drain.swift -o "$tmp/drain"
    status=0
    "$tmp/drain" > "$tmp/results" || status=$?
    cat "$tmp/results"
    python3 - "$arm" "$status" "$tmp/results" <<'PY'
import json, sys
with open(sys.argv[3]) as f:
    row, = (json.loads(s[len("LAB drain.all "):]) for s in f if s.startswith("LAB drain.all "))
if sys.argv[1] == "control":
    assert sys.argv[2] == "1" and len(row) == 8 and row[0] == 2688 and row[1] > 0
    assert row[2] == 0 and row[4] > 0 and row[5] > 0
else:
    assert sys.argv[2] == "0" and row == [2688] + [0] * 7
PY
done
