#!/bin/bash
set -euo pipefail
reports=()
if [[ ${1:-} == --report ]]; then
    [[ $# -gt 1 ]] || { echo "Provide a local diagnostic report" >&2; exit 64; }
    for file in "${@:2}"; do
        if [[ "$file" = /* ]]; then reports+=("$file"); else reports+=("$PWD/$file"); fi
    done
fi
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$tmp/cache}"
ulimit -c 0
python3 scripts/architecture.py
scripts/test-audio-processing.sh
scripts/test-pcm.sh
scripts/players/run.sh --check-ports
scripts/players/preflight.sh "${1:-}"
if [[ ${1:-} == --seed ]]; then
    scripts/players/overlaps.sh "${2:?Provide a seed in 1...100000}"
else
    scripts/players/overlaps.sh
fi
files=()
while IFS= read -r file; do files+=("$file"); done < <(find Sources/LightTTSRuntime -name '*.swift' ! -name TranscriptPasteboardItem.swift | sort)
files+=(Sources/LightTTS/MediaPauseSession.swift Tests/ScriptedPlayers/ImmediatePlayer.swift Sources/LightTTS/Playback/*.swift Tests/Portable/*.swift)
# Keep the full simulation inside its wall-clock budget even on slower hosts.
# Debug assertions also keep invariant diagnostics available on a failed seed.
swiftc -O -whole-module-optimization -assert-config Debug -parse-as-library "${files[@]}" -o "$tmp/sequence"
if [[ ${1:-} == --report ]]; then
    for file in "${reports[@]}"; do python3 scripts/replay.py "$tmp/sequence" "$file"; done
    exit
fi
args=("$tmp/sequence")
if [[ ${1:-} == --seed ]]; then args+=("${2:?Provide a seed in 1...100000}"); fi
if [[ ${1:-} == --trace ]]; then args+=(--trace "${2:?Provide comma-separated events}"); fi
python3 - "${args[@]}" <<'PY'
import subprocess, sys
subprocess.run(sys.argv[1:],check=True,timeout=90)
PY
if [[ ${1:-} == --mutate ]]; then
    python3 scripts/mutations.py "$tmp" "${files[@]}"
fi
