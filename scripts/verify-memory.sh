#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -s) == Linux ]]
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
unset ASAN_OPTIONS LSAN_OPTIONS
runtime=Sources/LightTTSRuntime
files=()
while IFS= read -r f; do files+=("$f"); done < <(find "$runtime" -name '*.swift' ! -name TranscriptPasteboardItem.swift | sort)
swiftc -g -Onone -whole-module-optimization -parse-as-library -sanitize=address \
    "${files[@]}" Sources/LightTTS/Platform/macOS/Capture/CaptureStorage.swift \
    Tests/Memory/Drain.swift -o "$tmp/drain"
if "$tmp/drain" --inject >"$tmp/control" 2>&1; then
    echo 'Leak probe accepted a reference cycle' >&2
    exit 1
fi
grep -q 'LeakSanitizer: detected memory leaks' "$tmp/control"
echo 'PASS leak probe rejected injected reference cycle'
"$tmp/drain"
