from collections import defaultdict
import json
import os
from pathlib import Path
import re
import select
import subprocess
import sys
import time
import uuid
from resources import report, rounded, sample, summary, timebase
policies = ['stock','worker','both','overlap','defer']
rows=defaultdict(list)
pending=defaultdict(int)
for total in [0,500]:
    folder=Path('library'+str(total)).resolve()
    folder.mkdir()
    entries=[dict(id=str(uuid.UUID(int=i+1)), text=('Generate a measurement, never use real input. '*58),
                  date=i, waveform=[.002711*n for n in range(48)],
                  segments=[dict(start=2*n,end=2*n+1.2) for n in range(31)]) for i in range(total)]
    (folder/'history.json').write_text(json.dumps(entries,separators=(',',':')))
    for trial in range(20):
        order = policies[trial % len(policies):]+policies[:trial % len(policies)]
        for policy in (order if trial%2==0 else order[::-1]):
            env = dict(os.environ,LIGHTTTS_TEST_AUDIO=str(Path('short.wav').resolve()),
                       LIGHTTTS_TEST_MODEL='uninstalled', STUDY=policy, START_DIRECTORY=str(folder),LIGHTTTS_TRACE='1')
            began=time.monotonic()
            name=f'{policy}.{total}'
            with Path('trace').open('wb') as err, subprocess.Popen([sys.argv[1],'-recordingWindow','Mini',
                  '-soundEffects','Off'], stdout=subprocess.PIPE, stderr=err, bufsize=0, env=env) as p:
                for stage in ['ready','opened','repeat','choices']:
                    if not select.select([p.stdout],[],[],15)[0]:
                        p.kill()
                        raise RuntimeError('launch timeout')
                    line=p.stdout.readline().split()
                    assert line and line==[b'PHASE',stage.encode(),str(total).encode()], (policy,stage)
                    point=sample(p.pid)
                    rows[name+'.'+stage].append([(time.monotonic()-began)*1000]+point)
                assert p.wait(timeout=3)==0
            trace={key.decode():int(now)*timebase/1e6 for key,now in re.findall(rb'LightTTS trace: ([a-z0-9-]+) mach=(\d+)',Path('trace').read_bytes())}
            pending[name] += int('menu-pending' in trace)
            def diff(a,b):
                return trace[b]-trace[a]
            rows[name+'.timing_ms'].append([diff('main-entry','appkit-ready'),
                diff('appkit-ready','status-item-created'),diff('inputs-init','inputs-listen'),
                diff('inputs-init','inputs-complete'), diff('main-entry','catalog-ready'),
                diff('recording-start-request','opened'), diff('main-entry','opened'),
                diff('menu-start','menu-pending' if 'menu-pending' in trace else 'menu-complete')])
        if (trial+1)%5==0: report('launches.'+str(total),(trial+1)*len(policies))
for key,values in sorted(rows.items()): report(key,summary(values))
report('menu_open_before_inputs',dict(pending))
