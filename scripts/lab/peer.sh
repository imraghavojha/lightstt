#!/bin/bash
# Compare actual release workers, with the same model files and the same generated mono samples.
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
root=$PWD
swift build -c release --product LightTTSEngine --disable-automatic-resolution
helper=$(swift build -c release --show-bin-path)/LightTTSEngine
clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cd "$tmp"
mkdir -p peer/Sources/{FluidAudioWorker,ParakeetProbe}
cd peer
pin=06b8c41330b9e022eac7188aa3abd7439d57d406
base="https://raw.githubusercontent.com/TypeWhisper/typewhisper-benchmark/$pin/bench/fluidaudio-worker"
while read -r hash file; do
    curl --proto '=https' --fail --silent --retry 4 --max-time 60 "$base/$file" -o "$file"
    echo "$hash  $file" | shasum -a 256 -c -
done <<'FILES'
d2575ce2f8c7a02c7d7106366448708c086bd96bdf2c8668ef3d192857815b37 Package.resolved
0c4dd15682b8de7686cdf0a879cd66365e9933a497ecd5353e60b47fe716d312 Package.swift
7207a0632587a74a68e511fcd4c23e2f6c2c0f641415a988f49c0e0056ca0457 Sources/FluidAudioWorker/Diarization.swift
ed9b80872bda15363b5118ec733102c9204818601c002ef3b65d0d9cdf6cabfb Sources/FluidAudioWorker/main.swift
FILES
# Empty source for an unbuilt, unrelated executable declared by the upstream manifest.
touch Sources/ParakeetProbe/main.swift
swift build -c release --product FluidAudioWorker --disable-automatic-resolution
[[ $(git -C .build/checkouts/FluidAudio rev-parse HEAD) == 0b1f46289fe27d95b5e66ad8be46e64f5ee02ae7 ]]
peer=$(swift build -c release --show-bin-path)/FluidAudioWorker
cd "$tmp"
python3 "$root/scripts/lab/fixtures.py"
python3 -u "$root/scripts/lab/peer.py" "$helper" "$peer"
