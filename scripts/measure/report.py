"""Print a comparison from a release-pair job log. Refuse incomplete or invalid runs."""
from collections import defaultdict
import json
import math
import re
import statistics
import sys

records = defaultdict(list)
for line in sys.stdin:
    item = re.search(r'(?:##\[notice\]|::notice::)(.+?) (\[.*\]|\{.*\}|[\d.]+)$', line.strip())
    if item:
        records[item[1]].append(json.loads(item[2]))


def one(key):
    if len(records[key]) != 1:
        raise ValueError(f'Expected one measurement of {key}')
    return records[key][0]


for key in ['word-check failures', 'PCM mismatches', 'direct helper vs rendered mismatches']:
    if one(key) != {'main': 0, 'candidate': 0}:
        raise ValueError('Integrity failure in ' + key)
seconds = one('idle seconds')
if not 600 <= seconds < 601:
    raise ValueError('Unexpected idle duration')
floor = one('sleep control delta')
print(f'Idle interval {seconds:.3f} s. Sleeping control {floor[0]:.5f} ms CPU, '
      f'{floor[1]:g} interrupt wakeups, {floor[2]:g} package wakeups, {floor[3]:g} mJ.\n')
names = ['main', 'candidate']


def pair(key):
    return tuple(one(name + ' ' + key) for name in names)


def change(a, b):
    return f'{100*(b/a-1):+.1f}%' if a else '—'


def table(title):
    print(f'\n#### {title}\n')
    print('| Metric | Main | Candidate | Change |')
    print('| --- | ---: | ---: | ---: |')


def row(label, a, b):
    print(f'| {label} | {a:.5f} | {b:.5f} | {change(a,b)} |')


for period, title in [('idle', 'Ten minutes idle'), ('per input minute', 'Active per minute of audio')]:
    table(title)
    data = pair(period + ' CPUms,irq,pkg,mJ,endMiB,maxMiB app/helper/sum')
    for i, metric in enumerate(['CPU ms', 'Interrupt wakeups', 'Package wakeups', 'Energy mJ']):
        for j, process in enumerate(['app', 'helper', 'total']):
            row(metric + ', ' + process, *(d[j][i] for d in data))
    if period == 'idle':
        table('Physical footprint in MiB')
        for i, metric in [(4, 'Idle end'), (5, 'Lifetime peak')]:
            for j, process in enumerate(['app', 'helper', 'sum' if i == 4 else 'upper bound']):
                row(metric + ', ' + process, *(d[j][i] for d in data))
        row('Concurrent peak sampled', *pair('sampled concurrent peak MiB'))
        for i, label in enumerate(['Helper empty', 'Helper loaded', 'Helper after inference', 'Load increment']):
            row(label, *(d[i] for d in pair('helper MiB empty,loaded,post-inference,load increment')))

for state in ['cold', 'warm']:
    print(f'\n#### {state.capitalize()} timings in milliseconds\n')
    print('| Stage | Main p50 | Candidate p50 | Change | Main p95 | Candidate p95 | Change |')
    print('| --- | ---: | ---: | ---: | ---: | ---: | ---: |')
    def timing(label, a, b):
        print(f'| {label} | {a[0]:.3f} | {b[0]:.3f} | {change(a[0],b[0])} | '
              f'{a[1]:.3f} | {b[1]:.3f} | {change(a[1],b[1])} |')
    data = pair(state + ' ready,inference,service-overhead,other,render,noninference ms')
    for i, metric in enumerate(['Launch to ready', 'Helper inference', 'Service overhead',
                                'Other app and observer', 'Stop to field display', 'All outside inference']):
        if state == 'cold' or i > 0:
            timing(metric, *(d[i] for d in data))
    if state == 'cold':
        for key, label in [('launch through first observed text ms','Launch to first field display'),
                           ('cold app/helper CPU ms','First take combined CPU ms')]:
            values = [records[name+' '+key] for name in names]
            if not any(values):
                continue
            expected = one('cold samples per version') if 'cold samples per version' in records else 4
            if any(len(samples) != expected for samples in values):
                raise ValueError('Incomplete cold sample')
            if 'CPU' in key:
                values = [[sum(v) for v in samples] for samples in values]
            timing(label, *[(statistics.median(v), sorted(v)[math.ceil(.95*len(v))-1]) for v in values])
