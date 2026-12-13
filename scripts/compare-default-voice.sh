#!/bin/bash
# Exercise the original system-voice assertion on both helpers with identical PCM.
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && $(uname -m) == arm64 ]]
tmp="$(mktemp -d)"
base=6090f82c45e584e778ac696627fb43e2e1238eeb
git worktree add --detach "$tmp/base" "$base"
src="$tmp/base"
mv "$src/Sources/LightTTSEngine/main.swift" "$src/Sources/LightTTSEngine/Helper.swift"
scripts/ci-model.sh
say -o "$tmp/regression.aiff" 'The quick brown fox jumps over the lazy dog.'
afconvert "$tmp/regression.aiff" "$tmp/regression.wav" -f WAVE -d LEI16@16000 -c 1
result=0
for name in main candidate; do
    if [[ "$name" == candidate ]]; then
        git archive HEAD Package.swift | tar -x -C "$src"
        python3 scripts/lab/check_manifest.py HEAD "$src"
        cmp Package.swift "$src/Package.swift"
        cmp Package.resolved "$src/Package.resolved"
        mv "$src/Sources" "$tmp/baseline-sources"
        cp -R Sources "$src/Sources"
        diff -qr Sources "$src/Sources"
    fi
    (cd "$src" && swift build --product LightTTSEngine)
    bin="$(cd "$src" && swift build --show-bin-path)"
    echo "Checking $name against the entire original sentence"
    if ! python3 scripts/test-helper-transcription.py "$bin/LightTTSEngine" "$tmp/regression.wav" "$tmp/$name.result"; then
        result=1
    fi
done
cmp -s "$tmp/main.result" "$tmp/candidate.result" || { echo "Helper results differ or are missing"; exit 1; }
echo "Both helpers returned identical bytes"
exit "$result"
