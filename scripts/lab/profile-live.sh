#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
root=$PWD
tmp=$(mktemp -d)
src="$tmp/source"
git worktree add --detach "$src" 3e5121a286f310162896ce4ee194285ecd9c2eb6
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
python3 scripts/lab/live-cost.py "$src"
python3 scripts/lab/profile-live.py "$src"
swift build -c release --product LightTTS --package-path "$src"
bin=$(swift build -c release --show-bin-path --package-path "$src")
cd "$tmp"
python3 -u "$root/scripts/lab/profile-live.py" "$bin/LightTTS" run
