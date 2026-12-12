"""Measure isolated encoders. Every value of every valid frame is compared in memory."""
from array import array
from pathlib import Path
import math
import random
import select
import subprocess
import sys
import time

from resources import delta, report, sample, summary

root = Path(sys.argv[1])
rng = random.Random(7728)


class Engine:
    def __init__(self, path, width, role):
        self.role = role
        self.out = Path(f'{role}.features')
        self.width = width
        self.times = []
        start = time.monotonic()
        self.proc = subprocess.Popen(['./probe', root, path, self.out], stdin=subprocess.PIPE,
                                     stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        assert self.read() == b'ready\n'
        report(role + '.load', [time.monotonic()-start, sample(self.proc.pid)])

    def read(self):
        assert select.select([self.proc.stdout], [], [], 120)[0], 'encoder hung'
        msg = self.proc.stdout.readline()
        assert msg, 'encoder exited'
        return msg

    def run(self):
        before = sample(self.proc.pid)
        start = time.monotonic()
        self.proc.stdin.write(b'in.pcm\n')
        self.proc.stdin.flush()
        nanos, frames, width = map(int, self.read().split())
        row = [nanos/1e6, (time.monotonic()-start)*1000] + delta(before, sample(self.proc.pid))
        self.times.append(row)
        data = self.out.read_bytes()
        assert 0 < frames <= width == self.width and len(data) == 4*1024*frames
        return data

    def close(self):
        self.proc.stdin.close()
        assert self.proc.wait(timeout=10) == 0


def trials():
    for key in ['short', 'brief', 'silence']:
        yield Path(key + '.pcm').read_bytes()
    speech = array('f', Path('long.pcm').read_bytes())
    for i in range(60):
        n = [12800, 16000, 60160, 60159, 46080][i] if i < 5 else rng.randint(8000, 60160)
        start = rng.randint(0, len(speech)-n)
        signal = speech[start:start+n]
        if i % 9 == 0:
            signal = array('f', (math.sin(.1*t)*.1 for t in range(n)))
        elif i % 7 == 0:
            signal = array('f', (v + rng.uniform(-.025, .025) for v in signal))
        yield signal.tobytes()
    if sys.argv[3] in ['dispatch', 'branchweights', 'adaptive']:
        lengths = [60161, 61439, 61440, 61441, 122880, 183000, 238720, 239999, 240000]
        for n in lengths + [rng.randint(60161, 240000) for _ in range(22)]:
            start = rng.randint(0, len(speech)-n)
            yield speech[start:start+n].tobytes()


original = Engine(root / 'Encoder.mlmodelc', 188, 'default')
short = Engine(Path('Short.mlmodelc').resolve(), int(sys.argv[2]), 'trial')
changed_lengths = []
different = 0
diff_values = 0
values = 0
worst = 0.
try:
    for i, pcm in enumerate(trials()):
        Path('in.pcm').write_bytes(pcm)
        a, b = (original.run(), short.run()) if i % 2 == 0 else (short.run(), original.run())
        assert len(a) == len(b)
        values += len(a) // 4
        if a != b:
            different += 1
            changed_lengths.append(len(a)//4096)
            diff_values += sum(x != y for x, y in zip(array('I', a), array('I', b)))
            worst = max(worst, max(abs(x-y) for x, y in zip(array('f', a), array('f', b))))
    for engine in (original, short):
        report(engine.role + '.first', engine.times[0])
        report(engine.role + '.warm_encoder_wall_resources', summary(engine.times[1:63]))
        if len(engine.times) > 63:
            report(engine.role + '.larger_windows', summary(engine.times[63:]))
    report('differing_lengths', sorted(changed_lengths))
    report('total_calls_differing_calls_values_differing_values_max_abs', [i+1, different, values, diff_values, worst])
finally:
    original.close()
    short.close()
assert different == 0, 'valid encoder features changed'
