"""Read one local report. Never print its name, arbitrary fields or exceptions."""
import json
import subprocess
import sys

def unique(pairs):
    fields = dict(pairs)
    if len(fields) != len(pairs):
        raise ValueError()
    return fields

try:
    with open(sys.argv[2], 'rb') as stream:
        raw = stream.read(32769)
    if len(raw) > 32768:
        raise ValueError()
    json.loads(raw.decode('utf-8'), object_pairs_hook=unique)
except (OSError, ValueError, RecursionError):
    sys.exit('Invalid diagnostic file')
run = subprocess.run([sys.argv[1], '--report'], input=raw, timeout=30)
sys.exit(run.returncode)
