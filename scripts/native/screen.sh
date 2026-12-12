#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
python3 scripts/native/instrument.py
swift build -c release --product LightTTS
app="$(swift build -c release --show-bin-path)/LightTTS"
clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cd "$tmp"
python3 "$root/scripts/lab/fixtures.py"
PYTHONPATH="$root/scripts/lab" python3 -u "$root/scripts/native/screen.py" "$app"
