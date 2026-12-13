#!/usr/bin/env bash
# Run the same checks locally and in Actions without downloading an Apple SDK,
# weights or any external Swift packages. Keep individual commands replayable.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -s) == Linux ]] || { echo 'Use the native job on macOS.' >&2; exit 64; }
unset PYTHONOPTIMIZE
export PYTHONDONTWRITEBYTECODE=1
for tool in cc git node python3 swift swiftc; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
swift --version
python3 -c 'import sys; sys.exit(0 if __debug__ and sys.version_info >= (3, 10) else "Use Python 3.10+ with assertions enabled")'
[[ -r /usr/include/openssl/sha.h ]] || { echo 'Install libssl-dev for the index parity test.' >&2; exit 1; }
git cat-file -e '6090f82c45e584e778ac696627fb43e2e1238eeb^{commit}' || {
    echo 'Fetch the base revision for scripts/compare-archive.sh. The test requires full history.' >&2
    exit 1
}
check() {
    echo "Testing $*"
    "$@"
}
check python3 scripts/candidate/audit_test.py
check python3 scripts/architecture.py --mutate
check scripts/inspect-swift.sh
check python3 scripts/lab/check_manifest.py --test
check python3 scripts/fixture-tests.py
check scripts/players/independent.sh --mutate
check scripts/portable.sh --mutate
check scripts/runtime-tests.sh
check scripts/journeys.sh --mutate
check scripts/compare-archive.sh
check scripts/compare-index.sh
check scripts/storage/run.sh
check scripts/worker.sh
check scripts/trace/run.sh
check node scripts/trace/test.js
check scripts/model-files.sh --mutate
check scripts/virtual/oracle.sh
echo 'PASS all Linux checks'
