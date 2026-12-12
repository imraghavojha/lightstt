#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Use the host parser distributed with the Linux Swift toolchain. This
# executable is a build check. LightTTS has no SwiftSyntax dependency.
resource=$(swiftc -print-target-info | python3 -c 'import json,sys;print(json.load(sys.stdin)["paths"]["runtimeResourcePath"])')
host="$resource/host"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
swiftc -I "$host" -L "$host" -Xlinker -rpath -Xlinker "$host" scripts/BoundaryRules.swift -o "$tmp/boundaries"
"$tmp/boundaries"
