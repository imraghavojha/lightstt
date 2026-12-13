#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
ulimit -c 0
runtime=Sources/LightTTSRuntime
swiftc -O -emit-module -emit-library -static -module-name LightTTSRuntime \
    -emit-module-path "$scratch/LightTTSRuntime.swiftmodule" \
    "$runtime"/{Recording/RecordingContracts,Shortcuts/ShortcutsContracts,Support/Diagnostics,Support/TraceEvent}.swift \
    -o "$scratch/runtime.a"
swiftc -O -warnings-as-errors -strict-concurrency=complete -parse-as-library -I "$scratch" \
    Sources/LightTTS/Platform/macOS/Diagnostics/{TraceArchive,TraceRecord,TraceJournal}.swift \
    Tests/Trace/TraceCheck.swift "$scratch/runtime.a" -o "$scratch/test"
"$scratch/test"
