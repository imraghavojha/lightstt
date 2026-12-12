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
    for path in Package.swift Package.resolved; do git show "$revision:$path" | cmp "$src/$path" -; done
    mv "$src/Sources" "$tmp/old-$name"
    git archive "$revision" Sources | tar -x -C "$src"
    find "$src/Sources" -type f -exec touch {} +
    python3 scripts/lab/live-cost.py "$src"
    swift build -c release --product LightTTS --package-path "$src"
    bin=$(swift build -c release --show-bin-path --package-path "$src")
    cp "$bin/LightTTS" "$tmp/$name"
done
cp -R "$bin"/*.bundle "$tmp/"
cd "$tmp"
python3 -u "$root/scripts/lab/live-cost.py"
