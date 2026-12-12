"""Latency and complete process CPU for randomized within-model scheduling changes."""
from collections import defaultdict
import json
import os
from pathlib import Path
import random
import select
import statistics
import subprocess
import sys
import time
from resources import delta, report, sample, summary

models = json.loads(Path(sys.argv[2], 'Sources/LightTTSCore/Resources/models.json').read_text())
randomizer = random.Random(965_711)
policies = ['normal','activity','latency','high','utility']
for name in ['parakeet-v3','whisper-tiny.en']:
    model = next(m for m in models if m['id'] == name)
    expected = {}
    rows = defaultdict(list)
    ratio = defaultdict(list)
    requests = 0
    for n in range(2):
        reader,writer = os.pipe()
        with os.fdopen(reader,'rb') as replies:
            helper = subprocess.Popen([sys.argv[1]],stdin=subprocess.PIPE,
                                      stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,
                                      pass_fds=(writer,),env=dict(os.environ,LIGHTTTS_REPLY_FD=str(writer)))
            os.close(writer)
            def request(action, **fields):
                global requests
                requests += 1
                helper.stdin.write(json.dumps(dict(id=str(requests),action=action,**fields)).encode()+b'\n')
                helper.stdin.flush()
                assert select.select([replies],[],[],90)[0], 'inference timeout'
                result = json.loads(replies.readline())
                assert result['id'] == str(requests) and not result.get('error')
                return result.get('text')
            try:
                request('warm',model=model)
                for clip in ['short','medium','brief','long']:
                    value = request('transcribe',audio=str(Path(clip+'.pcm').resolve()))
                    assert value and value.strip() and expected.setdefault(clip,value)==value
                order = ['brief','short','medium','short','long']*3
                randomizer.shuffle(order)
                for idx, clip in enumerate(order):
                    group = {}
                    sequence = policies[:]
                    randomizer.shuffle(sequence)
                    for policy in sequence:
                        before = sample(helper.pid)
                        start = time.monotonic()
                        text = request('transcribe',audio=str(Path(clip+'.pcm').resolve()),language=policy)
                        elapsed = (time.monotonic()-start)*1e3
                        cost = delta(before,sample(helper.pid))
                        assert text == expected[clip], 'result mismatch'
                        group[policy] = [elapsed,*cost]
                        rows[policy].append(group[policy])
                    for policy in policies:
                        ratio[policy].append([a/b for a,b in zip(group[policy][:2],group['normal'][:2])])
                helper.stdin.close()
                assert helper.wait(timeout=10)==0
            finally:
                if helper.poll() is None:
                    helper.kill()
                    helper.wait()
            report(name+'.rounds',len(rows['normal']))
    for policy in policies:
        report(name+'.'+policy+'.wall_ms_and_resource_columns',summary(rows[policy]))
        report(name+'.'+policy+'.within_clip_wall_cpu_ratio',summary(ratio[policy]))
        report(name+'.'+policy+'.total_cpu_ms',round(sum(row[1] for row in rows[policy]),2))
    report(name+'.complete',dict(requests=requests,failures=0))
