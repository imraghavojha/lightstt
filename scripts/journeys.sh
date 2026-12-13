#!/bin/bash
# Use production runtime services with in-memory ports. No audio devices,
# pasteboard, player, network or user preferences are needed.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$tmp/cache}"
ulimit -c 0
files=()
while IFS= read -r file; do files+=("$file"); done < <(find Sources/LightTTSRuntime -name '*.swift' ! -name TranscriptPasteboardItem.swift | sort)
# Flatten imports only. Test the production stopped-take implementation,
# not a second implementation of the commit or failure rules.
sed '/^import LightTTS/d' Sources/LightTTS/Recording/StoppedTake.swift > "$tmp/StoppedTake.swift"
sed '/^import LightTTS/d' Sources/LightTTS/Recording/TakeProcessor.swift > "$tmp/TakeProcessor.swift"
sed '/^import LightTTS/d' Sources/LightTTS/Recording/LiveCapture.swift > "$tmp/LiveCapture.swift"
sed -n '/^struct HistoryEntry:/,/^}/p' Sources/LightTTS/HistoryArchive.swift >> "$tmp/StoppedTake.swift"
files+=("$tmp/LiveCapture.swift" Sources/LightTTS/MediaPauseSession.swift Tests/ScriptedPlayers/ImmediatePlayer.swift Sources/LightTTS/Playback/*.swift
        Sources/LightTTSCore/SpeechError.swift "$tmp/StoppedTake.swift" "$tmp/TakeProcessor.swift"
        Tests/Portable/TestClock.swift Tests/Journeys/*.swift)
swiftc -O -whole-module-optimization -parse-as-library "${files[@]}" -o "$tmp/journeys"
mutate=no
if [[ ${1:-} = --mutate ]]; then mutate=yes; shift; fi
python3 - "$tmp/journeys" "$@" <<'PY'
import subprocess, sys
subprocess.run(sys.argv[1:], timeout=360, check=True)
PY
if [[ "$mutate" = yes ]]; then
    python3 scripts/journey-mutations.py "$tmp" "${files[@]}"
fi
