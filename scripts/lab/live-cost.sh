#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
root="$PWD"
tmp=$(mktemp -d)
src="$tmp/source"
base=6090f82c45e584e778ac696627fb43e2e1238eeb
git worktree add --detach "$src" "$base"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
names=(main candidate)
if [[ ${SOURCE_AUDIT:-} == 1 ]]; then
    names=(candidate)
    swiftc Tests/VirtualInput/ReadFixture.swift -o "$tmp/counters"
fi
for name in "${names[@]}"; do
    revision="$base"
    if [[ "$name" = candidate ]]; then revision=HEAD; fi
    echo "$name $(git rev-parse "$revision")"
    mv "$src/Sources" "$tmp/old-$name"
    git archive "$revision" Package.swift Sources | tar -x -C "$src"
    python3 scripts/lab/check_manifest.py "$revision" "$src"
    find "$src/Sources" -type f -exec touch {} +
    cp Tests/Hosted/InputCost.swift "$src/Sources/LightTTS/"
    flags=()
    if [[ $name == main ]]; then
        # This reviewed patch applies exclusively to the pinned, immutable base.
        git -C "$src" apply --unidiff-zero "$root/Tests/Controls/input-main.patch"
    else
        flags+=(-Xswiftc -DLIGHTTTS_LIVE)
        if [[ ${SOURCE_AUDIT:-} == 1 ]]; then
            cp Tests/Hosted/SourceCheck.swift "$src/Sources/LightTTS/"
            flags+=(-Xswiftc -DLIGHTTTS_SOURCE_AUDIT)
        fi
    fi
    swift build -c release --product LightTTS --package-path "$src" ${flags[@]+"${flags[@]}"}
    bin=$(swift build -c release --show-bin-path --package-path "$src")
    cp "$bin/LightTTS" "$tmp/$name"
done
cp -R "$bin"/*.bundle "$tmp/"
cd "$tmp"
python3 -u "$root/scripts/lab/live-cost.py"
