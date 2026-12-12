#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
swiftc --version
bash scripts/test-audio-processing.sh
scratch=$(mktemp -d "${TMPDIR:-/tmp}/lightstt-portable.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
swiftc -O Sources/LightTTS/InputChoices.swift \
    Sources/LightTTSRuntime/Audio/{AudioProcessing,RecordingWAV}.swift \
    Sources/LightTTSCore/{CancelRegistrationState,ToggleShortcutState}.swift \
    Tests/PortableChecks/main.swift -o "$scratch/check"
"$scratch/check"
