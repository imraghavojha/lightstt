#!/bin/bash
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
git archive 039d0461bb6ab40cb1fdc88fb5daf245aafc7a87 Sources | tar -xC "$tmp"
mkdir -p "$tmp/Tests/Hosted"
cp Tests/Hosted/PasteExercise.swift "$tmp/Tests/Hosted/"
root=$PWD
cd "$tmp"
"$root/scripts/lab/delivery.sh"
