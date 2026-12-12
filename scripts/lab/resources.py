import ctypes as c
import json
import math
import os
import statistics
import time

if os.getenv('RUNNER_ENVIRONMENT') != 'github-hosted':
    raise SystemExit('For a disposable runner only')

probe = c.CDLL('./resources.dylib')
probe.nanos.restype = c.c_double
timebase = probe.nanos()
cpu_unit = timebase
columns = ['cpu_ms', 'irq', 'pkg', 'energy_mJ', 'footprint', 'peak', 'rss', 'read', 'written']


def sample(pid):
    values = (c.c_uint64 * len(columns))()
    if probe.counters(pid, values) != 0:
        raise RuntimeError('process vanished or counter access failed')
    return [values[0] * cpu_unit / 1e6, values[1], values[2], values[3] / 1e6,
            *(v / 2**20 for v in values[4:])]


def delta(start, end, factor=1):
    assert len(start) == len(end) == len(columns)
    result = [b if i in (4, 5, 6) else (b - a) * factor for i, (a, b) in enumerate(zip(start, end))]
    assert min(result) >= 0, 'non-monotonic counter'
    return rounded(result)


def rounded(row):
    return [round(value, 5) for value in row]


def summary(rows):
    assert rows
    return [[round(statistics.median(col), 3), round(sorted(col)[math.ceil(.95 * len(col)) - 1], 3)]
            for col in zip(*rows)]


def report(label, value):
    # Callers supply aggregate numbers and fixed labels only. Never forward raw helper data.
    print('LAB ' + label + ' ' + json.dumps(value, separators=(',', ':'), allow_nan=False), flush=True)


initial = sample(os.getpid())[0]
began = time.process_time()
while time.process_time() - began < .11:
    pass
ratio = (sample(os.getpid())[0] - initial) / (1000 * (time.process_time() - began))
if abs(ratio - timebase) < .08 * timebase:
    cpu_unit = 1
elif abs(ratio - 1) >= .08:
    raise RuntimeError('process CPU calibration failed')
report('units', dict(clock_ns=timebase, cpu_ns=cpu_unit, columns=columns))
