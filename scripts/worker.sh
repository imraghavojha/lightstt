#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
cc -O2 Tests/Worker/Child.c -o "$tmp/LightTTSEngine"
swiftc -parse-as-library -O Tests/Worker/{Run,Stub}.swift Sources/LightTTSCore/{HelperProcess,HelperDownload}.swift -o "$tmp/Check"
python3 Tests/Worker/check.py "$tmp"
