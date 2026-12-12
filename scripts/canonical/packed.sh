#!/usr/bin/env bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
scripts/lab/blocks.sh --synthetic
tmp=$(mktemp -d)
path=Sources/LightTTS/Platform/macOS/Capture/HALInput.swift
{ echo 'import AVFoundation'; sed -n '/^final class InputBlock {/,/^}/p' "$path"; } > "$tmp/Block.swift"
{ echo 'import AVFoundation'; git show "17a68f4da5fc3e875589f33dffa2ae29d4dc5b9f:$path" |sed -n '/^final class InputBlock {/,/^}/p'|sed 's/class InputBlock/class PriorBlock/'; } > "$tmp/Prior.swift"
swiftc -parse-as-library -O -whole-module-optimization "$tmp/Block.swift" "$tmp/Prior.swift" scripts/canonical/Packed.swift -o "$tmp/study"
"$tmp/study"
