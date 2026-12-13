#!/bin/bash
# Keep the original default-voice regression as an independent required check.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
say -o "$tmp/regression.aiff" 'The quick brown fox jumps over the lazy dog.'
afconvert "$tmp/regression.aiff" "$tmp/regression.wav" -f WAVE -d LEI16@16000 -c 1
python3 scripts/test-helper-transcription.py "$(swift build --show-bin-path)/LightTTSEngine" "$tmp/regression.wav"
