#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
clang -O2 -fobjc-arc -c scripts/listener/reference.m -o "$tmp/ref.o"
for flag in -O -Onone; do
    swiftc -parse-as-library "$flag" -import-objc-header scripts/listener/reference.h         scripts/listener/Lifetime.swift "$tmp/ref.o" -o "$tmp/probe"
    echo "Observing actual listener release $flag"
    "$tmp/probe"
done
