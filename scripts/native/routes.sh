#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
git archive 039d0461bb6ab40cb1fdc88fb5daf245aafc7a87 Sources Tests Package.swift Package.resolved | tar -xC "$tmp"
python3 scripts/native/routes.py "$tmp"
swift build -c release --product LightTTS --package-path "$tmp"
bin="$(swift build -c release --show-bin-path --package-path "$tmp")"
python3 scripts/native/routes.py "$tmp" "$bin/LightTTS"
