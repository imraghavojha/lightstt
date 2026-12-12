#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
hal=Sources/LightTTSHAL
clang -O2 -fobjc-arc -I "$hal/include" -c scripts/listener/reference.m -o "$tmp/ref.o"
compile() {
    clang -O2 -fobjc-arc -I "$hal/include" -c "$2" -o "$tmp/owner.o"
    swiftc -parse-as-library "$1" -Xcc -I"$hal/include" -import-objc-header scripts/listener/reference.h \
        scripts/listener/Lifetime.swift "$tmp/ref.o" "$tmp/owner.o" -o "$tmp/probe"
}
for flag in -O -Onone; do
    compile "$flag" "$hal/LTHALObservation.m"
    echo "Observing actual listener release $flag"
    "$tmp/probe"
done
# Drop removal in a private copy. A nonzero exit alone is not a detection.
sed '/AudioObjectRemovePropertyListenerBlock/d' "$hal/LTHALObservation.m" >"$tmp/fault.m"
! cmp -s "$hal/LTHALObservation.m" "$tmp/fault.m"
compile -O "$tmp/fault.m"
status=0
"$tmp/probe" >"$tmp/control" || status=$?
test "$status" = 61
test "$(grep -c '^LAB listener.delta \[5, 500, 500,' "$tmp/control")" = 2
test "$(grep -c '^LAB listener.delta \[2, 500, 0,' "$tmp/control")" = 2
echo "PASS both leak controls retained all 500 tokens while both native controls released all 500"
