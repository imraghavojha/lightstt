"""Measure macOS runtime background activity alongside an inactive sleeping process."""
from collections import defaultdict
import select
import subprocess
import time
from resources import delta, report, sample, summary

stages = defaultdict(list)
apps = {}
policies = ['app', 'drawn', 'symbol', 'drawn-panel', 'symbol-panel']
try:
    for i, group in enumerate([policies, policies[::-1]]):
        for policy in group:
            child = apps[policy + str(i)] = subprocess.Popen(['./floor', policy], stdout=subprocess.PIPE)
            for n, phase in enumerate(['app', 'status', 'shown', 'hidden']):
                assert select.select([child.stdout], [], [], 10)[0]
                assert child.stdout.readline().strip() == f'phase {n}'.encode()
                stages[policy+'.'+phase].append(sample(child.pid))
    for key, values in stages.items():
        report(key, summary(values))
    apps['sleeper'] = subprocess.Popen(['/bin/sleep', '630'])
    time.sleep(1)
    def snapshot():
        return {k: sample(v.pid) for k, v in apps.items()}
    start = snapshot()
    begin = time.monotonic()
    time.sleep(600)
    end = snapshot()
    report('duration', time.monotonic() - begin)
    for key in apps:
        report(key + '.idle', delta(start[key], end[key]))
        assert apps[key].poll() is None
finally:
    for app in apps.values():
        if app.poll() is None:
            app.terminate()
            app.wait(timeout=10)
