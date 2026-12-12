from collections import defaultdict
import os
from pathlib import Path
import select
import subprocess
import sys
from resources import report, sample, summary, rounded

records = defaultdict(list)
order = ['retained', 'text', 'empty']
for i in range(3):
    for policy in [order, order[::-1], order[1:] + order[:1]][i]:
        settings = dict(os.environ, LIGHTTTS_TEST_AUDIO=str(Path('long.wav').resolve()),
                        LIGHTTTS_TEST_MODEL='uninstalled', STUDY=policy)
        with Path(policy + '.log').open('wb') as stderr, subprocess.Popen(
            [sys.argv[1], '--ui-fixture', '-soundEffects', 'Off', '-recordingWindow', 'Mini'],
            env=settings, stdout=subprocess.PIPE, stderr=stderr, bufsize=0) as app:
            times = []
            observed = []
            step = None
            while True:
                if not select.select([app.stdout], [], [], 20)[0]:
                    app.kill()
                    raise TimeoutError('UI unresponsive')
                line = app.stdout.readline()
                if not line:
                    break
                if not line.startswith(b'PATH '):
                    continue
                name = line.split()[1].decode()
                if name.startswith('step-'):
                    step = name
                    continue
                if name.startswith('record-'):
                    times.append(int(name.split('-')[1]) / 1e6)
                    continue
                records[policy+'.'+name].append(sample(app.pid))
                observed.append(name)
                report(policy+'.'+name+'.'+str(i), rounded(records[policy+'.'+name][-1]))
            assert app.wait(timeout=5) == 0, 'UI flow crashed after ' + str((observed[-1:], step, app.returncode))
            assert len(times) == 13 and observed == ['ready', 'active', 'after-cancel', 'after-repeats',
                'menu', 'menu-trim', 'settings-0', 'closed-0', 'settings-1', 'closed-1', 'settings-2', 'closed-2', 'end', 'settings-trim']
            records[policy + '.first_ms'].append(times[:1])
            records[policy + '.repeat_ms'].extend([[t] for t in times[1:]])

for key in sorted(records):
    report(key, summary(records[key]))
