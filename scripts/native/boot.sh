#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
revision=3feb0e90ef7da5e37fb90e2920c40aeb3f52a1c0
git worktree add --detach "$tmp/source" "$revision"
python3 scripts/native/meter_variants.py "$tmp/source"
python3 scripts/native/boot_stage.py "$tmp/source"
clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cd "$tmp/source"
swift build -c release --product LightTTS
app="$(swift build -c release --show-bin-path)/LightTTS"
cd "$tmp"
python3 "$root/scripts/lab/fixtures.py"
PYTHONPATH="$root/scripts/lab" python3 -u "$root/scripts/native/boot.py" "$app"
