#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
swiftc -O -parse-as-library scripts/native/HALTest.swift -o "$tmp/input"
python3 - "$tmp/input" <<'PY'
import os, re, subprocess, sys
def prop(name):
    return subprocess.run(['sysctl','-n',name],capture_output=True).stdout.strip()
assert prop('hw.model').startswith(b'VirtualMac') or prop('kern.hv_vmm_present')==b'1'
out=subprocess.run([sys.argv[1]],capture_output=True,timeout=90,env=dict(os.environ,VIRTUAL_RUNNER='yes'))
for line in out.stdout.splitlines():
    if re.fullmatch(rb'LAB hal\.[a-z]+ [\[\]0-9, -]+',line):
        print(line.decode())
assert out.returncode==0 and out.stdout.count(b'LAB hal.opened')==12, out.returncode
PY
