#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
root=$PWD
clang -Wall -O2 -c scripts/lab/regions.c -o "$tmp/regions.o"
clang -O2 -dynamiclib -framework Foundation scripts/lab/resources.m -o "$tmp/resources.dylib"
python3 - <<'PY'
from pathlib import Path
p=Path("Sources/LightTTSEngine/Helper.swift")
s=p.read_text()
a='                case "warm":'
assert s.count(a)==1
s=s.replace(a,'''                case "observe": lab_regions(0)
                case "hint": lab_regions(1)
''' + a)
s+='\n@_silgen_name("lab_regions") private func lab_regions(_ hint: Int32)\n'
p.write_text(s)
PY
swift build -c release --product LightTTSEngine -Xlinker "$tmp/regions.o"
helper=$(swift build -c release --show-bin-path)/LightTTSEngine
cd "$tmp"
python3 "$root/scripts/lab/fixtures.py"
python3 -u "$root/scripts/lab/regions.py" "$helper" "$root"
