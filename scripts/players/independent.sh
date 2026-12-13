#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
adapter=Sources/LightTTS/Playback/IndependentPlayers.swift
check() {
    swiftc -parse-as-library -O Sources/LightTTS/MediaPauseSession.swift Sources/LightTTS/Playback/PlayerPermission.swift \
        scripts/players/Independent.swift "$@" -o "$tmp/independent"
    "$tmp/independent"
}
check "$adapter"
if [[ ${1:-} == --sanitize ]]; then
    check "$adapter" -sanitize=thread
elif [[ ${1:-} == --mutate ]]; then
    # Reintroduce cross-player blocking. Require all twelve delays without
    # turning an unrelated compiler error, crash or timeout into a pass.
    python3 - "$adapter" "$tmp/Mutant.swift" <<'PY3'
from pathlib import Path
import sys
code = Path(sys.argv[1]).read_text()
start = code.index("        guard let first = jobs.first")
end = code.index("        group.wait()", start) + len("        group.wait()")
Path(sys.argv[2]).write_text(code[:start] + "        for job in jobs { job.run() }" + code[end:])
PY3
    swiftc -parse-as-library -O Sources/LightTTS/MediaPauseSession.swift Sources/LightTTS/Playback/PlayerPermission.swift \
        scripts/players/Independent.swift "$tmp/Mutant.swift" -o "$tmp/mutant"
    rc=0
    "$tmp/mutant" >"$tmp/log" || rc=$?
    [[ $rc == 42 ]]
    grep -Fx 'LAB independent.blocked [12, 12]' "$tmp/log"
    echo 'PASS detected sequential player commands'
fi
