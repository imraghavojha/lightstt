#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
Tests/LightTTSTests/build-checks.sh "$TMP" Tests/LightTTSTests/HelperFailureChecks.swift
TMPDIR="$TMP/" "$TMP/checks" --ui-fixture
