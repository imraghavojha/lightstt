#!/bin/bash
set -euo pipefail
test "$RUNNER_ENVIRONMENT" = github-hosted
[[ $(sysctl -n hw.model) == VirtualMac* && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
Tests/LightTTSTests/build-checks.sh "$tmp" Tests/Hosted/QuitAlert.swift
status=0
for option in --recover --discard; do
    mkdir "$tmp/$option"
    log="$tmp/$option/log"
    TMPDIR="$tmp/$option/" "$tmp/checks" --ui-fixture -recordingSound None -soundEffects Off "$option" > "$log" 2>"$log.errors" || {
        status=1
        grep -Eo 'QuitAlert.swift:[0-9]+' "$log.errors" | head -n 3 || true
    }
    grep '^LAB quit.action' "$log" || status=1
    grep -q '^LAB quit.action \[., 5, 7\]$' "$log" || status=1
done
exit "$status"
