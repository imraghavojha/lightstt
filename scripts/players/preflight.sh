#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ulimit -c 0
swiftc -O -parse-as-library Sources/LightTTS/MediaPauseSession.swift \
    Sources/LightTTS/Playback/PlayerPermission.swift Tests/ScriptedPlayers/ImmediatePlayer.swift scripts/players/Preflight.swift -o "$tmp/preflight"
"$tmp/preflight"
if [[ ${1:-} == --mutate ]]; then
    for control in serialize hold restore; do
        if [[ $control = serialize ]]; then
            sed 's/guard let permissionProbe else {/if true {/' Sources/LightTTS/MediaPauseSession.swift | \
                 sed 's/permissionProbe.visit(ids/permissionProbe!.visit(ids/' >"$tmp/Adapter.swift"
            status=43
        elif [[ $control = restore ]]; then
            sed 's/guard let permissionProbe else {/if phase == .resume || permissionProbe == nil {/' \
                Sources/LightTTS/MediaPauseSession.swift | sed 's/permissionProbe.visit(ids/permissionProbe!.visit(ids/' >"$tmp/Adapter.swift"
            status=45
        else
            sed '/preflight?.signal()/d' Sources/LightTTS/MediaPauseSession.swift >"$tmp/Adapter.swift"
            status=44
        fi
        swiftc -O -parse-as-library "$tmp/Adapter.swift" Sources/LightTTS/Playback/PlayerPermission.swift Tests/ScriptedPlayers/ImmediatePlayer.swift \
            scripts/players/Preflight.swift -o "$tmp/fault"
        result=0
        "$tmp/fault" >"$tmp/control" || result=$?
        cat "$tmp/control"
        [[ $result == "$status" ]]
        if [[ $control = serialize ]]; then
            grep -q '^LAB preflight.overlap \[60, 6, 6,' "$tmp/control"
        elif [[ $control = restore ]]; then
            test "$(grep -c '^LAB preflight.restore \[[01], [01], 0,' "$tmp/control")" = 4
        else
            test "$(grep -c '^LAB preflight.cancel \[[12], 0,' "$tmp/control")" = 2
        fi
        echo "PASS detected preflight fault $control"
    done
fi
