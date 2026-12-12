#!/bin/bash
set -euo pipefail
test "$RUNNER_ENVIRONMENT" = github-hosted
[[ $(sysctl -n hw.model) == VirtualMac* && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
# Compile with the same product sources as the offline delegate tests.
sed -e 's@Tests/LightTTSTests/HelperFailureChecks.swift@Tests/Hosted/QuitAlert.swift@' \
    -e '/^TMPDIR=/,$d' -e 's@^cd .*@cd .@' -e '/^trap /d' -e 's@^TMP=.*@TMP=$tmp@' \
    Tests/LightTTSTests/run-checks.sh > "$tmp/build.sh"
source "$tmp/build.sh"
status=0
for option in --recover --discard; do
    mkdir "$tmp/$option"
    log="$tmp/$option/log"
    TMPDIR="$tmp/$option/" "$tmp/checks" --ui-fixture -recordingSound None -soundEffects Off "$option" > "$log" 2>/dev/null || status=1
    grep '^LAB quit.action' "$log" || status=1
    grep -q '^LAB quit.action \[., 5, 7\]$' "$log" || status=1
done
exit "$status"
