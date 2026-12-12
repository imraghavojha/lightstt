#!/usr/bin/env bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $GITHUB_ACTIONS == true && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
swiftc -O -parse-as-library -module-name LightTTSRuntime -emit-module -emit-library \
  $(find Sources/LightTTSRuntime -name '*.swift') \
  -emit-module-path "$tmp/LightTTSRuntime.swiftmodule" -o "$tmp/libLightTTSRuntime.dylib"
python3 - "$tmp" <<'PY'
from pathlib import Path
import sys
src=Path('Sources/LightTTS/Platform/macOS/Insertion/ClipboardSession.swift')
code=src.read_text()
anchor='let count = board.changeCount\n        guard count == cleared, let actual'
assert code.count(anchor)==1
read='let actual = board.string(forType: .string)'
assert code.count(read)==1
code=code.replace(read, 'let actual = ClipboardRace.read(board)')
(Path(sys.argv[1])/src.name).write_text(code.replace(anchor,'ClipboardRace.interrupt(board)\n        '+anchor))
PY
swiftc -O -parse-as-library -L "$tmp" -I "$tmp" -lLightTTSRuntime -Xlinker -rpath -Xlinker "$tmp" \
    "$tmp/ClipboardSession.swift" Tests/Hosted/ClipboardRace.swift -o "$tmp/check"
"$tmp/check"
