"""Compare paced CPU and wall cost in each process. Do not print samples."""
import collections
import json
import math
import statistics
import subprocess
import sys

rows = collections.defaultdict(list)
modes = ['file', 'direct', 'pipe', 'shared','rights','unlinked']
for duration, rounds in [(1,100),(3,80),(15,60),(60,40),(300,15)]:
    for order in (modes, modes[::-1]):
        for mode in order:
            run = subprocess.run([sys.argv[1], mode, str(duration), str(rounds)],
                                 check=False, timeout=120, capture_output=True)
            if run.returncode:
                print('failure',mode,duration,run.returncode)
                if run.stdout.startswith(b'receive-fault-'): print(run.stdout[:20])
                raise RuntimeError('transfer failed')
            times = json.loads(run.stdout)
            assert len(times)==rounds
            rows[duration,mode].extend(times)
    for mode in modes:
        values = rows[duration,mode]
        out = [[round(statistics.median(c),4), round(sorted(c)[math.ceil(.95*len(c))-1],4)]
               for c in zip(*values)]
        print('LAB transfer.%ss.%s %s'%(duration,mode,json.dumps(out)), flush=True)
print('LAB verified_rounds', sum(map(len, rows.values())))
