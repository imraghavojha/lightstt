"""Separate measurement of sustained RSS, footprint, and mapped clean pages."""
from pathlib import Path
import json
import os
import select
import subprocess
import sys
import tempfile
import time
from resources import delta, report, rounded, sample, summary

catalog = json.loads(Path(sys.argv[2], 'Sources/LightTTSCore/Resources/models.json').read_text())
reference = {}
report('map_columns', dict(total='RSS physical internal external compressed reusable max_RSS virtual',
                           kinds='resident dirty private reusable readonly_clean advised records'))
for engine_id in ('parakeet-v3','whisper-tiny.en'):
    model = next(m for m in catalog if m['id'] == engine_id)
    for rep, hint in enumerate([False, True, True, False]):
        name = engine_id + '.' + str(rep) + ('-hint.' if hint else '-control.')
        r, w = os.pipe()
        with os.fdopen(r, 'rb') as replies, tempfile.TemporaryFile() as log:
            proc = subprocess.Popen([sys.argv[1]], env=dict(os.environ, LIGHTTTS_REPLY_FD=str(w)),
                                    pass_fds=(w,), stdin=subprocess.PIPE,
                                    stdout=subprocess.DEVNULL, stderr=log)
            os.close(w)
            ordinal = 0

            def request(action, **fields):
                global ordinal
                ordinal += 1
                cmd = dict(id=str(ordinal), action=action, **fields)
                proc.stdin.write(json.dumps(cmd).encode() + b'\n')
                proc.stdin.flush()
                assert select.select([replies], [], [], 120)[0], 'timeout'
                obj = json.loads(replies.readline())
                assert obj['id'] == str(ordinal) and not obj.get('error')
                return obj.get('text')

            def observe(stage, advise=False):
                request('hint' if advise else 'observe')
                maps = os.pread(log.fileno(), os.fstat(log.fileno()).st_size, 0).splitlines()
                parsed = [json.loads(x[4:]) for x in maps if x.startswith(b'MAP ')]
                assert parsed
                if stage:
                    report(name+stage, parsed[-1])

            def speech(clip):
                start = time.monotonic()
                result = request('transcribe', audio=str(Path(clip+'.pcm').resolve()))
                wall = (time.monotonic()-start)*1e3
                assert result and result.strip()
                key = (engine_id,clip)
                assert result == reference.setdefault(key,result), 'nonidentical transcription'
                return wall
            try:
                observe('empty')
                request('warm', model=model)
                observe('loaded')
                speech('short')
                observe('short')
                speech('long')
                observe('long', hint)
                time.sleep(.5)
                observe('settled')
                pairs = []
                for i in range(24):
                    before = sample(proc.pid)
                    start = time.monotonic()
                    observe(None, hint)
                    overhead = (time.monotonic()-start)*1000
                    ready = sample(proc.pid)
                    latency = speech('brief' if i%2 else 'medium')
                    end = sample(proc.pid)
                    pairs.append([latency, overhead, end[0]-before[0], ready[6], end[6], end[4]])
                report(name+'warm_ms_overhead_cpu_RSS_before_after_footprint', summary(pairs))
                observe('final')
                proc.stdin.close()
                assert proc.wait(timeout=20) == 0
            finally:
                if proc.poll() is None:
                    proc.kill()
                    proc.wait(timeout=10)
report('map_parity', dict(models=2, speech=208, different=0))
