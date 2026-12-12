#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
src="$tmp/source"
base=$(git rev-parse 35117a4)
mkdir -p "$src"
git archive "$base" Package.swift Package.resolved Tests | tar -x -C "$src"
for name in old candidate; do
    revision="$base"
    if [[ "$name" = candidate ]]; then revision=HEAD; fi
    echo "$name $(git rev-parse "$revision")"
    for path in Package.swift Package.resolved; do git show "$revision:$path" | cmp "$src/$path" -; done
    git archive "$revision" Sources | tar -x -C "$src"
    find "$src/Sources" -type f -exec touch {} +
    python3 scripts/lab/capture-stress.py "$src"
    swift build -c release --product LightTTS --package-path "$src"
    bin=$(swift build -c release --show-bin-path --package-path "$src")
    python3 -u scripts/lab/capture-stress.py "$bin/LightTTS" "$name"
    mv "$src/Sources" "$tmp/used-$name"
done
