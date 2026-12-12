#!/bin/bash
# Compile the production writer in isolation on both hosts. Linux uses
# libcrypto for the same SHA-256 primitive supplied by CommonCrypto on macOS.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if [[ $(uname -s) == Linux ]]; then
    cat > "$tmp/module.modulemap" <<'MAP'
module SystemSHA [system] {
    header "/usr/include/openssl/sha.h"
    link "crypto"
    export *
}
MAP
fi
sed '/^import LightTTS/d' Sources/LightTTS/HistoryArchive.swift > "$tmp/HistoryArchive.swift"
sed '/^import LightTTSCore$/d' Sources/LightTTS/History/HistoryIndex.swift > "$tmp/HistoryIndex.swift"
swiftc -O -parse-as-library -I "$tmp" "$tmp/HistoryArchive.swift" "$tmp/HistoryIndex.swift" \
    Sources/LightTTS/History/{RecordingCleanup,HistoryFolderCopy}.swift Sources/LightTTSRuntime/Capture/PCM16k.swift Sources/LightTTSRuntime/Audio/{AudioProcessing,RecordingWAV}.swift Sources/LightTTSCore/HistoryPersistence.swift \
    Tests/Hosted/IndexComparison.swift Tests/Hosted/FolderCopy.swift Tests/Hosted/ReconnectedFolder.swift -o "$tmp/study"
if [[ ${1:-} == --cost ]]; then
    git show ea6409e:Sources/LightTTS/History/HistoryIndex.swift |sed '/^import LightTTSCore$/d' >"$tmp/HistoryIndex.swift"
    swiftc -O -parse-as-library -I "$tmp" "$tmp/HistoryArchive.swift" "$tmp/HistoryIndex.swift" \
    Sources/LightTTS/History/{RecordingCleanup,HistoryFolderCopy}.swift Sources/LightTTSRuntime/Capture/PCM16k.swift Sources/LightTTSRuntime/Audio/{AudioProcessing,RecordingWAV}.swift Sources/LightTTSCore/HistoryPersistence.swift \
    Tests/Hosted/IndexComparison.swift Tests/Hosted/FolderCopy.swift Tests/Hosted/ReconnectedFolder.swift -o "$tmp/previous"
    "$tmp/previous"
    "$tmp/study"
fi
if [[ ${1:-} == --cost ]]; then
    [[ "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
    root=$PWD
    clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
    cd "$tmp"
    python3 -u "$root/scripts/lab/index.py"
else
    "$tmp/study"
fi
