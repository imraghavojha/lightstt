#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$tmp/cache}"
ulimit -c 0
python3 scripts/architecture.py
scripts/test-audio-processing.sh
files=()
while IFS= read -r file; do files+=("$file"); done < <(find Sources/LightTTSRuntime -name '*.swift' ! -name TranscriptPasteboardItem.swift | sort)
files+=(Sources/LightTTS/MediaPauseSession.swift Tests/Portable/Sequences.swift)
swiftc -parse-as-library "${files[@]}" -o "$tmp/sequence"
python3 - "$tmp/sequence" <<'PY'
import subprocess, sys
subprocess.run([sys.argv[1]],check=True,timeout=90)
PY
if [[ ${1:-} == --mutate ]]; then
    python3 scripts/mutations.py "$tmp" "${files[@]}"
fi
