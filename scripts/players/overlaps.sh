#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ulimit -c 0
swiftc -O -parse-as-library Sources/LightTTS/MediaPauseSession.swift \
    Sources/LightTTS/Playback/PlayerPermission.swift Tests/ScriptedPlayers/ImmediatePlayer.swift scripts/players/Overlaps.swift -o "$tmp/players"
"$tmp/players" "$@"
