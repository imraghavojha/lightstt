#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
swiftc -parse-as-library Tests/Worker/Allocation.swift Sources/LightTTS/Platform/macOS/Transcription/HelperAllocation.swift -o "$tmp/Environment"
[[ $(MallocLargeCache=1 "$tmp/Environment") == inherited ]]
[[ $(env -u MallocLargeCache -u MallocSpaceEfficient "$tmp/Environment") == uncached ]]
cc -O2 Tests/Worker/Child.c -o "$tmp/LightTTSEngine"
swiftc -parse-as-library -O Tests/Worker/{Run,Stub}.swift Sources/LightTTSCore/{HelperProcess,HelperDownload}.swift -o "$tmp/Check"
python3 Tests/Worker/check.py "$tmp"
