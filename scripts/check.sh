#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/check-format.sh

swift build
swift test
scripts/test-audio-processing.sh
Tests/LightTTSTests/run-checks.sh
scripts/ci-inference.sh
scripts/voice-control.sh
