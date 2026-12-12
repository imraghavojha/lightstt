#!/bin/bash
set -euo pipefail
[[ $RUNNER_ENVIRONMENT == github-hosted && $(uname -m) == arm64 ]]
tmp=$(mktemp -d)
python3 scripts/native/streams.py "$tmp"
swiftc -O -whole-module-optimization -parse-as-library "$tmp"/*.swift scripts/native/Streams.swift -o "$tmp/stream"
python3 - "$tmp/stream" <<'PY'
from collections import defaultdict
import sys, subprocess, json, statistics
a = subprocess.run([sys.argv[1]],capture_output=True,timeout=160)
data = defaultdict(list)
all_rows=[]
for line in a.stdout.splitlines():
    if line.startswith(b'LAB stream.'):
        print(line.decode())
    if not line.startswith(b'ROW '): continue
    row = json.loads(line[4:])
    all_rows.append(row)
    if row[3]!=60: continue
    k = '.'.join(str(row[j]) for j in (0,1,2,6))
    data[k].append(row[7:])
for k,v in data.items():
    print('LAB stream.'+k, json.dumps([round(statistics.median(col),6) for col in zip(*v)]))
if all_rows: print('LAB stream.request_count',len(all_rows))
if a.returncode != 0:
    import re
    for l in [l for l in a.stdout.splitlines() if re.fullmatch(rb'CASE [0-9 ]+',l)][-1:]:
        print(l.decode())
    print(re.findall(rb'([A-Za-z0-9]+.swift:[0-9]+)',a.stderr)[:6])
assert a.returncode == 0, ('stream status',a.returncode)
assert len(all_rows) == 860
controls=[r for r in all_rows if r[6]==0]
print('LAB stream.main',json.dumps(dict(lost_frames=sum(r[10] for r in controls),short=sum(r[10]>0 for r in controls),prefix_mismatch=sum(r[11]==0 for r in controls))))
print('LAB stream.meter_max_diff',max(r[-1] for r in all_rows if r[6]!=0))
PY
