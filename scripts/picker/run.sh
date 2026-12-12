#!/bin/bash
set -euo pipefail
[[ "$GITHUB_ACTIONS" == true && "$RUNNER_ENVIRONMENT" == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
git archive HEAD Sources Tests Package.swift Package.resolved | tar -xC "$tmp"
python3 scripts/picker/control.py "$tmp"
swiftc -parse-as-library -O scripts/picker/Operate.swift -o "$tmp/driver"
swift build -c release --product LightTTS --package-path "$tmp"
bin="$(swift build -c release --show-bin-path --package-path "$tmp")"
for pass in 1 2; do
    echo "Checking Settings and menu selection in launch $pass"
    python3 scripts/picker/control.py "$bin/LightTTS" "$tmp/driver"
done
