"""Standalone workers only. Include prewarm, startup and recurrent costs. No raw responses."""
from collections import defaultdict
import json
import os
from pathlib import Path
import select
import subprocess
import sys
from time import monotonic
import wave

from model import model
from resources import sample, delta, summary, report, rounded

with wave.open('silence.wav', 'wb') as silence:
    silence.setparams((1, 2, 16000, 48000, 'NONE', 'none'))
    silence.writeframes(bytes(96000))

catalog = dict(id='parakeet-v3', name='Parakeet TDT 0.6B v3', engine='parakeet', version='v3')
plan = ['brief', 'short', 'medium', 'long', 'silence', 'short', 'brief', 'short', 'medium', 'long']
output = defaultdict(dict)
metrics = defaultdict(list)
report('input_s', {k: Path(k + '.pcm').stat().st_size / 64000 for k in plan})


def run(worker, index):
    is_peer = worker == 'typewhisper'
    path = sys.argv[2 if is_peer else 1]
    env = dict(os.environ)
    if not is_peer:
        read, write = os.pipe()
        env['LIGHTTTS_REPLY_FD'] = str(write)
    start = monotonic()
    child = subprocess.Popen([path], stdin=subprocess.PIPE, env=env, bufsize=0,
                             pass_fds=() if is_peer else (write,), stderr=subprocess.DEVNULL,
                             stdout=subprocess.PIPE if is_peer else subprocess.DEVNULL)
    if not is_peer:
        os.close(write)
    replies = child.stdout if is_peer else os.fdopen(read, 'rb', buffering=0)

    def reply():
        deadline = monotonic() + 120
        while True:
            assert select.select([replies], [], [], max(0, deadline - monotonic()))[0], 'worker timeout'
            line = replies.readline()
            assert line, 'worker exited early'
            if line.startswith(b'{'):
                return json.loads(line)

    def send(number, clip=None):
        if is_peer:
            fields = dict(id=number, model=catalog['id'], local=str(model), version='v3')
            fields.update(file=str(Path(clip + '.wav').resolve())) if clip else fields.update(load=True)
        else:
            fields = dict(id=str(number), action='transcribe' if clip else 'warm')
            fields.update(audio=str(Path(clip + '.pcm').resolve())) if clip else fields.update(model=catalog)
        child.stdin.write(json.dumps(fields).encode() + b'\n')
        response = reply()
        assert response['id'] == fields['id'] and 'error' not in response, 'worker request failed'
        return response.get('text')

    def metric(label, t, before=None):
        row = sample(child.pid)
        values = rounded([(monotonic() - t) * 1000] + (delta(before, row) if before else row))
        metrics[worker+'.'+label].append(values)
        if before is None:
            report(worker+'.'+label+'.'+str(index), values)

    try:
        if is_peer:
            assert reply()['ready']
        send(0)
        metric('load', start)
        for i, clip in enumerate(['short'] + plan*2):
            before = sample(child.pid)
            t = monotonic()
            value = send(i+1, clip)
            metric('first' if i == 0 else clip, t, before)
            if i == 0:
                metric('launch_through_first', start)
            assert bool((value or '').strip()) == (clip != 'silence'), 'silent or speech input check'
            assert value == output[worker].setdefault(clip, value), 'unstable worker results'
        metric('through_21', start)
        child.stdin.close()
        assert child.wait(timeout=12) == 0
    finally:
        if child.poll() is None:
            child.kill()
            child.wait(timeout=10)
        replies.close()


for idx, tag in enumerate(['lighttts', 'typewhisper', 'typewhisper', 'lighttts'] * 2):
    run(tag, idx)
report('text_matches', {clip: value == output['typewhisper'][clip] for clip, value in output['lighttts'].items()})
for key, rows in sorted(metrics.items()):
    report(key, [len(rows), *summary(rows)])
