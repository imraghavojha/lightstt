#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
git archive HEAD Sources Tests Package.swift Package.resolved | tar -xC "$tmp"
python3 scripts/virtual/check.py "$tmp"
swift build -c release --product LightTTS --package-path "$tmp"
bin="$(swift build -c release --show-bin-path --package-path "$tmp")"
python3 scripts/virtual/check.py "$tmp" "$bin/LightTTS"
