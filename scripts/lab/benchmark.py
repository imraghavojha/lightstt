"""Disposable helper experiments. Emit measurements and equality counts only."""
from pathlib import Path
import json
import os
import re
import select
import subprocess
import sys
import time

from resources import sample, report, delta, rounded, summary

catalog = dict(id='parakeet-v3', name='Parakeet TDT 0.6B v3', engine='parakeet', version='v3')
trials = ['short', 'silence', 'brief', 'medium', 'short', 'long', 'medium', 'brief',
          'short', 'brief', 'long', 'medium', 'brief', 'short', 'long']
references = {}
failures = 0
report('audio-seconds', {clip: Path(clip + '.pcm').stat().st_size / 64000 for clip in sorted(set(trials))})


def measure(mode, iteration):
    global failures
    r, w = os.pipe()
    env = dict(os.environ, LIGHTTTS_REPLY_FD=str(w), V3_PROBE=mode)
    log = Path(f'{mode}-{iteration}.log')
    launch = time.monotonic()
    with os.fdopen(r, 'rb') as replies, log.open('xb') as stderr:
        engine = subprocess.Popen([sys.argv[1]], stdin=subprocess.PIPE, stderr=stderr,
                                  stdout=subprocess.DEVNULL, pass_fds=(w,), env=env)
        os.close(w)

        def run(number, action, **kwargs):
            offset = log.stat().st_size
            initial = sample(engine.pid)
            command = json.dumps(dict(id=str(number), action=action, **kwargs)).encode()
            start = time.monotonic()
            engine.stdin.write(command + b'\n')
            engine.stdin.flush()
            assert select.select([replies], [], [], 120)[0], 'helper timeout'
            data = replies.readline()
            elapsed = (time.monotonic() - start) * 1000
            assert data, 'helper exited during ' + action
            result = json.loads(data)
            assert result['id'] == str(number) and not result.get('error'), 'helper failed during ' + action
            costs = delta(initial, sample(engine.pid))
            times = re.findall(rb'v3-stage-ns (\d+) (\d+) (\d+)', log.read_bytes()[offset:])
            stages = rounded([sum(map(int, col)) / 1e6 for col in zip(*times)])
            return result.get('text'), [round(elapsed, 4)] + costs + [len(times)] + stages

        try:
            time.sleep(.5)
            empty = rounded(sample(engine.pid))
            _, warm = run(0, 'warm', model=catalog)
            devices, = re.findall(rb'v3-devices ([a-z,]+)', log.read_bytes())
            device_list = devices.decode().split(',')
            assert set(device_list) <= {'cpu', 'gpu', 'ane', 'other'}
            report(mode + '-loaded', [iteration, device_list, empty, warm])
            data = {}
            mismatch = 0
            for n, clip in enumerate(trials, 1):
                text, row = run(n, 'transcribe', audio=str(Path(clip + '.pcm').resolve()))
                assert len(row) == 14 and row[10] >= 1
                if clip == 'silence':
                    assert not (text or '').strip(), 'silent hallucination'
                else:
                    assert text and text.strip(), 'empty speech'
                if text != references.setdefault(clip, text):
                    mismatch += 1
                key = 'first' if n == 1 else clip
                data.setdefault(key, []).append(row)
                if n == 1:
                    report(mode + '-first', row)
            for key, rows in data.items():
                if key != 'first':
                    report(mode + '-' + key, summary(rows))
            report(mode + '-samples-mismatches', [len(trials), mismatch])
            failures += mismatch
            engine.stdin.close()
            assert engine.wait(timeout=10) == 0
        finally:
            if engine.poll() is None:
                engine.kill()
                engine.wait(timeout=10)


report('row', ['wall_ms', 'cpu_ms', 'irq', 'pkg', 'mJ', 'footprint', 'peak', 'rss', 'read', 'written',
               'windows', 'mel_ms', 'encoder_ms', 'decode_ms'])
for index, mode in enumerate(['current', 'cpu', 'local', 'serial', 'current']):
    measure(mode, index)
assert failures == 0, 'experimental outputs differ from the released engine'
