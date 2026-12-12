#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
swiftc -O -parse-as-library Sources/LightTTSCore/PCMExchange.swift Tests/Hosted/PCMExercise.swift -o "$tmp/test"
mkdir "$tmp/private"
"$tmp/test" "$tmp/private"
