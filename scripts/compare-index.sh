#!/bin/bash
# Compile the production writer in isolation on both hosts. Linux uses
# libcrypto for the same SHA-256 primitive supplied by CryptoKit on macOS.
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
    Sources/LightTTS/History/RecordingCleanup.swift Sources/LightTTSRuntime/Capture/PCM16k.swift Sources/LightTTSRuntime/Audio/{AudioProcessing,RecordingWAV}.swift Sources/LightTTSCore/HistoryPersistence.swift \
    Tests/Hosted/IndexComparison.swift -o "$tmp/study"
if [[ ${1:-} == --cost ]]; then
    [[ "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
    git show '8db7fb75065032203960af1f083ef74ca637a954:Sources/LightTTS/History/HistoryIndex.swift' | sed '/^import LightTTSCore$/d' > "$tmp/PerRow.swift"
swiftc -O -parse-as-library -I "$tmp" "$tmp/HistoryArchive.swift" "$tmp/PerRow.swift" \
    Sources/LightTTS/History/RecordingCleanup.swift Sources/LightTTSRuntime/Capture/PCM16k.swift Sources/LightTTSRuntime/Audio/{AudioProcessing,RecordingWAV}.swift Sources/LightTTSCore/HistoryPersistence.swift \
    Tests/Hosted/IndexComparison.swift -o "$tmp/study-row"
    root=$PWD
    clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
    cd "$tmp"
    python3 -u "$root/scripts/lab/index.py"
else
    "$tmp/study"
fi
