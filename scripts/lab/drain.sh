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
i=0
for source in 4bbe65497b11aa44f822bf186cc961455a95dd7c 84f0021f419e549864814599257c89a8bf17ee69 candidate; do
    echo "LAB drain.arm [$i]"
    if [[ $source == candidate ]]; then
        cp "$source_path" "$tmp/stream.swift"
    else
        git cat-file blob "$source" > "$tmp/stream.swift"
    fi
    swiftc -O -parse-as-library "$tmp/stream.swift" scripts/lab/DrainCost.swift -o "$tmp/time"
    "$tmp/time"
    swiftc -O -parse-as-library "$tmp/stream.swift" "$tmp/Frozen.swift" scripts/lab/Drain.swift -o "$tmp/drain"
    if "$tmp/drain"; then echo "LAB drain.exit [$i,0]"; else echo "LAB drain.exit [$i,1]"; failed=1; fi
    i=$((i+1))
done
exit "${failed:-0}"
