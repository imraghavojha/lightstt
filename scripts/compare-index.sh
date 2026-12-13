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
compile_index() {
    swiftc -O -parse-as-library -I "$tmp" "$tmp/HistoryArchive.swift" "$tmp/HistoryIndex.swift" \
    Sources/LightTTS/History/{RecordingCleanup,HistoryFolderCopy}.swift Sources/LightTTSRuntime/Capture/PCM16k.swift Sources/LightTTSRuntime/Audio/{AudioProcessing,RecordingWAV}.swift Sources/LightTTSCore/HistoryPersistence.swift \
    Tests/Hosted/IndexComparison.swift Tests/Hosted/FolderCopy.swift Tests/Hosted/ReconnectedFolder.swift -o "$1"
}
if [[ ${1:-} == --pair ]]; then
    compile_index "$tmp/writer1"
    git cat-file blob 1bbd57de9300e855c203a05515c1ea895dfbd2a9 | sed '/^import LightTTSCore$/d' > "$tmp/HistoryIndex.swift"
    compile_index "$tmp/writer0"
    "$tmp/writer0"
    "$tmp/writer1"
    if [[ $(uname -s) == Darwin ]]; then
        [[ "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
        clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
    fi
    root=$PWD
    cd "$tmp"
    python3 -u "$root/scripts/lab/index_trial.py"
    exit
fi
compile_index "$tmp/study"
if [[ ${1:-} == --cost ]]; then
    [[ "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
    root=$PWD
    clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
    cd "$tmp"
    python3 -u "$root/scripts/lab/index.py"
else
    "$tmp/study"
fi
