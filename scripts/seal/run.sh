#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
[[ "$(sysctl -n hw.model)" == VirtualMac* ]]
root=$PWD
tmp=$(mktemp -d)
src="$tmp/source"
base=6090f82c45e584e778ac696627fb43e2e1238eeb
git worktree add --detach "$src" "$base"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
for name in main control trial; do
    flags=()
    case "$name" in
        main) rev="$base"; flags=(-Xswiftc -DLEGACY) ;;
        control) rev=98edc1b ;;
        trial) rev=HEAD ;;
    esac
    echo "$name $(git rev-parse "$rev")"
    for path in Package.swift Package.resolved; do git show "$rev:$path" | cmp "$src/$path" -; done
    mv "$src/Sources" "$tmp/old-$name"
    git archive "$rev" Sources | tar -x -C "$src"
    find "$src/Sources" -type f -exec touch {} +
    python3 scripts/seal/prepare.py "$src" "$name"
    if [[ "$name" == main ]]; then
        swift build -c release --product LightTTS --package-path "$src" "${flags[@]}"
    else
        swift build -c release --product LightTTS --package-path "$src"
    fi
    bin=$(swift build -c release --show-bin-path --package-path "$src")
    cp "$bin/LightTTS" "$tmp/$name"
done
cp -R "$bin"/*.bundle "$tmp/"
cd "$tmp"
PYTHONPATH="$root/scripts/lab" python3 -u "$root/scripts/seal/run.py"
