#!/bin/bash
set -euo pipefail
[[ $GITHUB_ACTIONS == true && $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
[[ $(sysctl -n hw.model) == VirtualMac* ]]
tmp=$(mktemp -d)
swiftc -O -parse-as-library scripts/board/Costs.swift -o "$tmp/costs"
python3 -u - "$tmp/costs" <<'PY'
import json,math,subprocess,sys,statistics
p=subprocess.run(sys.argv[1:],timeout=240,capture_output=True)
measure={}
for line in p.stdout.splitlines():
    if line.startswith(b'fault '):
        print('LAB board.fault',int(line.split()[-1]))
    if not line.startswith(b'cost '): continue
    case,trial,method,*row = json.loads(line.split(b' ',1)[1])
    assert len(row)==8
    measure.setdefault((case,method), []).append(row)
assert p.returncode==0, p.returncode
print('LAB board.count',sum(map(len,measure.values())))
assert len(measure)==6*4
for (case,method),rows in sorted(measure.items()):
    assert len(rows)==(40 if case==5 else 160)
    out=[[round(f(v),1) for f in (statistics.median,lambda d: sorted(d)[math.ceil(.95*len(d))-1],statistics.mean)] for v in zip(*rows)]
    print('LAB board.type'+str(case),json.dumps([method,*out]))
PY
