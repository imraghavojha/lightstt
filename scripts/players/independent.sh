#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
swiftc -parse-as-library -O Sources/LightTTS/MediaPauseSession.swift Sources/LightTTS/Playback/PlayerPermission.swift \
    scripts/players/Independent.swift -o "$tmp/independent"
"$tmp/independent"
