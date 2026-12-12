"""No speakers, online inference, TCC changes or output of clipboard contents."""
import ctypes
import json
import os
from pathlib import Path
import re
import select
import subprocess
import sys
import threading
import time
from fixtures import sound
from resources import report, rounded, sample

assert os.environ['GITHUB_ACTIONS'] == 'true'
root = Path(sys.argv[1])
app = Path('exercise.app/Contents').resolve()
catalog = json.loads((root/'Sources/LightTTSCore/Resources/models.json').read_text())
sound('short', 'The quick brown fox jumps over the lazy dog.')
audio = Path('short.pcm').resolve()
expected = {}
for engine_id in ('whisper-tiny.en', 'parakeet-v3'):
    model = next(m for m in catalog if m['id'] == engine_id)
    assert model['engine'] in ('whisper', 'parakeet')
    r, w = os.pipe()
    with os.fdopen(r, 'rb') as responses:
        helper = subprocess.Popen([str(app/'Helpers/LightTTSEngine')],
                                  env=dict(os.environ, LIGHTTTS_REPLY_FD=str(w)),
                                  pass_fds=(w,), stdin=subprocess.PIPE,
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.close(w)
        try:
            for action, fields in [('warm', {'model': model}), ('transcribe', {'audio': str(audio)})]:
                helper.stdin.write(json.dumps(dict(action=action, id=action, **fields)).encode()+b'\n')
                helper.stdin.flush()
                assert select.select([responses], [], [], 120)[0], 'reference timeout'
                result = json.loads(responses.readline())
                assert result['id'] == action and not result.get('error')
            assert result.get('text', '').strip(), 'empty reference'
            expected[engine_id] = result['text']
        finally:
            helper.stdin.close()
            assert helper.wait(timeout=30) == 0
out = Path('expected.json').resolve()
out.write_text(json.dumps(expected))
required = ['ready', 'capture', 'switch-at-stop', 'switch-in-flight', 'concurrent-history',
            'cancel-inference', 'recovery', *(f'cancels-{n}' for n in range(200, 10001, 200)),
            'engine-exit', 'retry-failed-take', 'devices', 'menu-settings-input', *(f'settings-{n}' for n in range(1,101)), 'quit']
env = dict(os.environ, LAB_REPORTS=str(Path.cwd()), EXPECTED=str(out), PCM=str(audio), LAB_FAULT=str(Path("fail-once").resolve()),
           LIGHTTTS_TEST_AUDIO=str(Path('short.wav').resolve()), LIGHTTTS_TEST_PASTE='1',
           LAB_HISTORY=str(Path('history').resolve()))
env.pop('LIGHTTTS_TEST_MODEL', None)
child = subprocess.Popen([str(app/'MacOS/LightTTS')], env=env, stdout=subprocess.PIPE,
                         stderr=subprocess.PIPE, bufsize=0)
errors = []


def consume():
    # Keep only the source filename and line of a trap. No native messages.
    for line in child.stderr:
        for match in re.finditer(rb'([a-zA-Z]+\.swift):([0-9]+)', line):
            errors.append((match[1].decode(), int(match[2])))


def workers():
    pids = subprocess.run(['pgrep', '-P', str(child.pid)], capture_output=True)
    assert pids.returncode in (0, 1)
    return [int(pid) for pid in pids.stdout.split()]


threading.Thread(target=consume, daemon=True).start()
seen = set()
counts = ctypes.CDLL("./counts.dylib")
measurements = []
def handles(pid):
    items = (ctypes.c_uint64 * 5)()
    assert counts.lifetime(pid, items) == 0
    return list(items)

try:
    for stage in required:
        heap = None
        limit = time.monotonic() + 150
        while True:
            assert select.select([child.stdout], [], [], max(0, limit-time.monotonic()))[0], stage
            line = child.stdout.readline()
            assert line, 'unexpected termination before ' + stage
            if re.fullmatch(rb'(FAULT|OBSERVE) [0-9]{1,4}\n',line):
                label, number = line.split()
                report('exercise.'+label.decode().lower(),int(number))
                assert label != b'FAULT', 'hosted assertion failed'
            if re.fullmatch(rb"HEAP [0-9]+ [0-9]+ [0-9]+\n",line):
                heap = list(map(int, line.split()[1:]))
            if line.startswith(b'CHECK '):
                assert line.strip() == b'CHECK '+stage.encode(), 'unexpected transition'
                break
        if stage == 'quit':
            break
        pids = workers()
        seen.update(pids)
        report('exercise.' + stage, {'app': rounded(sample(child.pid)), 'children': len(pids)})
        if stage.startswith(('cancels-','settings-')):
            assert heap is not None and all(0<v for v in heap)
            props = handles(child.pid)
            measurements.append((stage, heap, props))
            report("growth.snapshot", [len(measurements), heap, props])
        if stage.startswith('cancels-'):
            assert len(pids) == 1, 'extra resident helper or missing model'
            report('exercise.worker.' + stage, rounded(sample(pids[0])))
    assert child.wait(timeout=30) == 0
    for pid in seen:
        try:
            os.kill(pid, 0)
        except ProcessLookupError:
            continue
        state = subprocess.run(['ps', '-o', 'state=', '-p', str(pid)], capture_output=True)
        report('exercise.childAfterQuit', dict(visible=True, zombie=state.stdout.strip().startswith(b'Z'),
                                             stillPresent=state.returncode == 0))
        raise AssertionError('left a child running')
    data = json.loads(Path('history/history.json').read_text())
    assert len(data) == len({v['id'] for v in data}) == 4
    assert Path('fail-once.read').read_bytes() == audio.read_bytes()
    assert all(item['text'] == expected['whisper-tiny.en'] for item in data)
    files = list(Path('history/Recordings').glob('*.wav'))
    assert len(files) == 4 and {f.name for f in files} == {v['audioFile'] for v in data}
    assert all(f.read_bytes()[44:] == audio.read_bytes() for f in files)
    for file, required in [('switch.json',['submitted','modelDeferred','clipboardVerified']),
                            ('failure.json',['recoveryQueued','inputChanged','cancel'])]:
        raw=Path(file).read_bytes()
        record=json.loads(raw)
        assert len(raw)<=32768 and 1<=len(record['events'])<=128
        assert record['schema']==4 and (file!='failure.json' or record['wrapped'])
        events=[row['event'] for row in record['events']]
        assert all(tag in events for tag in required), (file, 'missing event')
        if file=='switch.json':
            assert events.count('submitted')==3
            assert len(record['takes'])==len(events)
            tagged=[i for event,i in zip(events,record['takes']) if event=='submitted']
            assert len(set(tagged))==3 and all(1<=v<=128 for v in tagged)
        for secret in [*expected.values(),'fixture-headset','fixture-internal','LightTTS-Fixture']:
            assert secret.encode('utf8') not in raw
        report('exercise.trace',[len(events),len(raw),record['wrapped']])
    assert len(measurements)==150
    report('exercise.passed', dict(cancels=10000, rewrites=2, saved=4, helperFaults=1, recovered=1, model_count=2, orphaned=0))
finally:
    if child.poll() is None:
        child.kill()
        child.wait(timeout=10)
    if errors:
        report('exercise.fault_locations', errors[-3:])
