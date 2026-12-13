#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
files=Sources/LightTTSCore/LocalModelAssets.swift
swiftc -parse-as-library -O "$files" Tests/Assets/Assets.swift -o "$tmp/assets"
"$tmp/assets"
if [[ ${1:-} == --mutate ]]; then
    sed 's/info.st_size > 0/info.st_size >= 0/' "$files" > "$tmp/broken.swift"
    swiftc -parse-as-library -O "$tmp/broken.swift" Tests/Assets/Assets.swift -o "$tmp/reject"
    if "$tmp/reject" > "$tmp/log"; then echo 'empty model file escaped detection' >&2; exit 1; fi
    grep -qx 'FAIL accepted empty file' "$tmp/log"
    echo 'PASS caught injected empty-file acceptance'
fi
