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
swiftc -O -parse-as-library "$source_path" "$tmp/Frozen.swift" scripts/lab/Drain.swift -o "$tmp/drain"
"$tmp/drain"
