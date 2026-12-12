#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
trap 'rm -rf "$tmp"' EXIT
swiftc -parse-as-library Tests/VirtualInput/{Signature,Faults}.swift -o "$tmp/verify"
"$tmp/verify"
