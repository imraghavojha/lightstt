#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
swiftc -parse-as-library Tests/Worker/Allocation.swift Sources/LightTTS/Platform/macOS/Transcription/HelperAllocation.swift -o "$tmp/Environment"
[[ $(MallocLargeCache=1 "$tmp/Environment") == inherited ]]
[[ $(env -u MallocLargeCache -u MallocSpaceEfficient "$tmp/Environment") == uncached ]]
swiftc -O -parse-as-library Tests/Worker/Replies.swift \
    Sources/LightTTS/Platform/macOS/Transcription/HelperReplies.swift -o "$tmp/Replies"
"$tmp/Replies"
cc -O2 Tests/Worker/Child.c -o "$tmp/LightTTSEngine"
if [[ $(uname -s) == Darwin ]]; then
    launcher=Sources/LightTTS/Platform/macOS/Transcription
    sed '/^import LightTTSCore$/d' "$launcher/HelperLauncher.swift" > "$tmp/HelperLauncher.swift"
    swiftc -parse-as-library -O Tests/Worker/Launcher.swift "$tmp/HelperLauncher.swift" \
        "$launcher/HelperAllocation.swift" Sources/LightTTSCore/HelperProcess.swift -o "$tmp/Spawn"
    "$tmp/Spawn" "$tmp/LightTTSEngine"
fi
swiftc -parse-as-library -O Tests/Worker/{Run,Stub}.swift Sources/LightTTSCore/{HelperProcess,HelperDownload}.swift -o "$tmp/Check"
python3 Tests/Worker/check.py "$tmp"
