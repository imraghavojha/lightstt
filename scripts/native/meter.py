from collections import defaultdict
import os
from pathlib import Path
import select
import subprocess
import sys
from resources import rounded, delta, sample, report, summary

rows = defaultdict(list)
policies = ['stock','both','host','path','hostpath','mirror','hostmirror','still','direct']
for i in range(4):
    for name in (policies,policies[::-1],policies[3:]+policies[:3],(policies[3:]+policies[:3])[::-1])[i]:
        settings = dict(os.environ,LIGHTTTS_TEST_AUDIO=str(Path('long.wav').resolve()),
                        LIGHTTTS_TEST_MODEL='uninstalled', STUDY=name)
        with subprocess.Popen([sys.argv[1],'--ui-fixture','-soundEffects','Off','-recordingWindow','Mini'],
             stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,bufsize=0,env=settings) as process:
            first = None
            for stage in ['ready','opened','meter','cancel','processed','repeat','error','menu']:
                while True:
                    if not select.select([process.stdout],[],[],20)[0]:
                        process.kill()
                        raise RuntimeError('unresponsive meter')
                    line = process.stdout.readline()
                    assert line, (name,stage)
                    if line.startswith(b'START '):
                        rows[name+'.startup_ms'].append([float(line.split()[1])])
                    if line.startswith(b'PHASE '):
                        assert line.split()[1].decode() == stage
                        point = sample(process.pid)
                        if stage=='opened': first=point
                        if stage=='meter':
                            frames=int(line.split()[2])
                            assert frames >= 90
                            rows[name+'.meter_per_100'].append(delta(first,point,100/frames))
                        rows[name+'.'+stage].append(point)
                        break
            assert process.wait(timeout=5)==0
            report(name+'.ready_to_repeat.'+str(i),rounded(rows[name+'.repeat'][-1]))
for k,v in sorted(rows.items()): report(k,summary(v))
