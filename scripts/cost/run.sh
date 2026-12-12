#!/bin/bash
set -euo pipefail
[[ "$RUNNER_ENVIRONMENT" == github-hosted && "$GITHUB_ACTIONS" == true && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
git worktree add --detach "$tmp/probe" HEAD
cd "$tmp/probe"
python3 scripts/cost/patch.py .
scripts/lab/releases.sh visible
