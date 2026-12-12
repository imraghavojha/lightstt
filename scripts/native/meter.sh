#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
revision=ea8691d8475c006c8362d8bc5c93e976c09bbe6a
git worktree add --detach "$tmp/source" "$revision"
python3 scripts/native/meter_variants.py "$tmp/source"
clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cd "$tmp/source"
swift build -c release --product LightTTS
app="$(swift build -c release --show-bin-path)/LightTTS"
cd "$tmp"
python3 "$root/scripts/lab/fixtures.py"
PYTHONPATH="$root/scripts/lab" python3 -u "$root/scripts/native/meter.py" "$app"
