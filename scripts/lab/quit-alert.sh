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
[[ $status == 0 ]] || exit "$status"
# Reintroduce the extra flush in an isolated translation unit. Only the
# specific discard assertion after all three modal dialogs counts.
mkdir "$tmp/mutation"
sed 's/await recordings.finishApprovedQuit()/await recordings.flush()/' \
    Sources/LightTTS/AppController.swift > "$tmp/mutation/AppController.swift"
grep -q 'await recordings.flush()' "$tmp/mutation/AppController.swift"
Tests/LightTTSTests/build-checks.sh "$tmp/mutation" Tests/Hosted/QuitAlert.swift "$tmp/mutation/AppController.swift"
if TMPDIR="$tmp/mutation/" "$tmp/mutation/checks" --ui-fixture -recordingSound None -soundEffects Off --discard \
    > "$tmp/out" 2>"$tmp/errors"; then
    echo "Unexpectedly accepted a write after explicit discard"
    exit 1
fi
grep -q '^LAB quit.action \[1, 5, 6\]$' "$tmp/out"
grep -q 'Discard authorized a write after the volume recovered' "$tmp/errors"
echo 'PASS detected reintroduced save after explicit discard'
