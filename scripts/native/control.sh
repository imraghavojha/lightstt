#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
root=$PWD
src=$PWD/scripts/native
clang -O2 -fobjc-arc -c "$src/Accessory.m" -o "$tmp/Accessory.o"
clang -O2 -fobjc-arc -DENTRY=1 -framework AppKit "$src/Accessory.m" -o "$tmp/objc"
swiftc -O "$src/Control.swift" "$tmp/Accessory.o" -framework AppKit -o "$tmp/swift"
swiftc -O -DHOSTING "$src/Control.swift" "$tmp/Accessory.o" -framework AppKit -o "$tmp/hosting"
rustc --version
rustc --edition 2021 -O -C link-arg="$tmp/Accessory.o" -l framework=AppKit -l framework=Foundation \
    -l objc "$src/control.rs" -o "$tmp/rust"
clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
cd "$tmp"
PYTHONPATH="$root/scripts/lab" python3 -u "$src/control.py"
