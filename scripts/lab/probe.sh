#!/bin/bash
set -euo pipefail
[[ ${RUNNER_ENVIRONMENT:-} == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
root=$PWD
swift package resolve
pin=6b516c3dbf6275cff692ea38bed2bd5764ea74cd
[[ $(git -C .build/checkouts/FluidAudio rev-parse HEAD) == "$pin" ]]
mkdir FluidAudio
git -C .build/checkouts/FluidAudio archive "$pin" | tar -x -C FluidAudio
python3 scripts/lab/instrument.py
swift build -c release --product LightTTSEngine
helper=$(swift build -c release --show-bin-path)/LightTTSEngine
clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cd "$tmp"
python3 "$root/scripts/lab/fixtures.py"
python3 -u "$root/scripts/lab/benchmark.py" "$helper"
