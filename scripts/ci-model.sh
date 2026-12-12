#!/bin/bash
set -euo pipefail
python3 - <<'PY'
import json, pathlib, hashlib, subprocess
m = next(m for m in json.load(open('Sources/LightTTSCore/Resources/models.json')) if m['id']=='whisper-tiny.en')
p = pathlib.Path.home()/'Library/Application Support/LightTTS/Models'/m['id']
p.parent.mkdir(parents=True, exist_ok=True)
if not p.exists():
    subprocess.run(['curl','-fsSL','--retry','3',m['url'],'-o',p],check=True)
if hashlib.sha256(p.read_bytes()).hexdigest()!=m['sha256']:
    raise SystemExit('model checksum mismatch')
print('Verified model', m['id'], m['sha256'])
PY
