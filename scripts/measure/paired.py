"""Paired observation of the released app's paced file-input path. Hosted runner only."""
import ctypes as c
import json
import math
import os
from pathlib import Path
import re
import select
import struct
import statistics
import subprocess
import time
import threading
import wave
import uuid

assert os.environ['GITHUB_ACTIONS'] == 'true'
probe = c.CDLL('./probe.dylib')
probe.scale.restype = c.c_double
probe.render.restype = c.c_uint64
scale = probe.scale()
clock = time.monotonic
with wave.open('in.wav') as audio:
    duration = audio.getnframes() / audio.getframerate()
print('seconds of input', duration, 'ns per mach tick', scale)


def report(label, values):
    print('::notice::' + label + ' ' + json.dumps(values, separators=(',', ':')))


def usage(pid):
    buf = (c.c_uint64 * 6)()
    assert probe.sample(pid, buf) == 0, 'process vanished or counters unavailable'
    return [buf[0]*cpu_scale/1e6, buf[1], buf[2], buf[3]/1e6, buf[4]/2**20, buf[5]/2**20]


def measurements(before, after, factor=1):
    rows = [[(b-a)*factor for a,b in zip(x[:4], y)] + y[4:] for x,y in zip(before,after)]
    return [[round(v, 5) for v in row] for row in rows + [list(map(sum,zip(*rows)))]]


def percentiles(rows):
    return [[round(statistics.median(col), 3), round(sorted(col)[math.ceil(.95*len(col))-1], 3)]
            for col in zip(*rows)]


def children(pid):
    return list(map(int,subprocess.check_output(['pgrep','-P',str(pid)]).split()))


# Calibrate process CPU units independently of the trace timebase.
cpu_scale = scale
initial = usage(os.getpid())[0]
cpu_start = time.process_time()
while time.process_time()-cpu_start < .08:
    pass
ratio = (usage(os.getpid())[0]-initial)/((time.process_time()-cpu_start)*1000)
if abs(ratio-scale)<.1*scale:
    cpu_scale = 1
else:
    assert abs(ratio-1)<.1, 'unknown process CPU units'
report('CPU ns per unit',cpu_scale)


def reference_output(name):
    path = Path('control.pcm').resolve()
    with wave.open('in.wav') as wav:
        n = wav.getnframes()
        pcm = struct.unpack('<%dh'%n, wav.readframes(n))
        path.write_bytes(struct.pack('<%df'%n,*(v/32768 for v in pcm)))
    r,w = os.pipe()
    env = dict(os.environ,LIGHTTTS_REPLY_FD=str(w))
    with os.fdopen(r,'rb') as replies, subprocess.Popen(
            [f'./{name}.app/Contents/Helpers/LightTTSEngine'], stdin=subprocess.PIPE,
            stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL, pass_fds=(w,),env=env) as engine:
        os.close(w)
        def request(action,**kwargs):
            engine.stdin.write(json.dumps(dict(id=action,action=action,**kwargs)).encode()+b'\n')
            engine.stdin.flush()
            assert select.select([replies],[],[],90)[0], 'reference timeout'
            answer = json.loads(replies.readline())
            assert answer['id']==action and not answer.get('error'), 'reference helper error'
            return answer.get('text')
        time.sleep(.5)
        empty = usage(engine.pid)[4]
        request('warm',model=dict(id='whisper-tiny.en', name='Whisper Tiny EN',engine='whisper'))
        loaded = usage(engine.pid)[4]
        text = request('transcribe',audio=str(path))
        used = usage(engine.pid)[4]
        report(name+' helper MiB empty,loaded,post-inference,load increment',
               [round(v,3) for v in [empty,loaded,used,loaded-empty]])
        engine.stdin.close()
        engine.wait(timeout=10)
    assert text, 'empty standalone result'
    words = re.findall(r'\w+', text.lower())
    expected = 'the quick brown fox jumps over the lazy dog'.split()
    report(name+' standalone count and mismatched word positions',
           [len(words),[i for i,w in enumerate(expected) if words[i:i+1]!=[w]]])
    return text.encode()


class App:
    def __init__(self, name):
        self.name = name
        self.bundle = ('com.lighttts.measure.' + name).encode()
        # Old helper stderr shares the app's open file description. Truncating
        # that path for a new process can move the observer beyond new writes.
        instance = name + '-' + uuid.uuid4().hex
        self.log = Path(instance+'.trace')
        marker = Path(instance+'.ready').resolve()
        env = dict(os.environ, LIGHTTTS_TEST_AUDIO=str(Path('in.wav').resolve()),
                   LIGHTTTS_CONTROL_PCM=str(Path('control.pcm').resolve()),
                   LIGHTTTS_TEST_PASTE='1', LIGHTTTS_TEST_MODEL='whisper-tiny.en',
                   LIGHTTTS_LAUNCH_MARKER=str(marker), LIGHTTTS_TRACE='1')
        self.launch = clock()
        with self.log.open('xb') as log:
            self.p = subprocess.Popen([f'./{name}.app/Contents/MacOS/LightTTS',
                '-modelIdleTimeoutSeconds','300','-soundEffects','Off'], env=env,
                stdin=subprocess.PIPE,stdout=subprocess.DEVNULL,stderr=log)
        while not marker.exists():
            assert self.p.poll() is None and clock()-self.launch<30, 'launch failed'
            time.sleep(.005)
        self.ready = (clock()-self.launch)*1000
        self.helper = None
        self.rows = []
        self.worker_counts = []
        self.first = True
        self.peak = 0
        self.sampling = threading.Event()

    def sample_memory(self):
        while not self.sampling.wait(.05):
            self.peak = max(self.peak, sum(row[4] for row in self.sample()))

    def sample(self):
        return [usage(self.p.pid), usage(self.helper)]

    def command(self):
        self.p.stdin.write(b'T')
        self.p.stdin.flush()

    def take(self, distributed=False):
        text = c.create_string_buffer(4096)
        probe.render(-1,text,len(text))
        count = probe.boardCount()
        pos = self.log.stat().st_size
        probe.toggle(self.bundle) if distributed else self.command()
        time.sleep(duration)
        deadline = clock()+30
        while 'fixture-eof' not in self.stages(pos):
            if self.p.poll() is not None or clock() >= deadline:
                report(self.name+' missing frame after stages',list(self.stages(pos)))
                report('all stage names',list(self.stages(0)))
                report('offset and size',[pos,self.log.stat().st_size])
                raise RuntimeError('missing final frame')
            time.sleep(.01)
        if not self.helper:
            pids = children(self.p.pid)
            assert len(pids)==1, 'unexpected helper count'
            self.helper, = pids
        probe.toggle(self.bundle) if distributed else self.command()
        deadline = clock()+60
        while True:
            rendered = probe.render(count,text,len(text))
            if rendered:
                break
            if self.p.poll() is not None or clock()>=deadline:
                report('delivery failed after stages',list(self.stages(pos)))
                raise RuntimeError('missing clipboard delivery')
            time.sleep(.001)
        if self.first:
            self.first = False
            report(self.name+' launch through first observed text ms',round((clock()-self.launch)*1000,3))
        if text.value != reference:
            changed[self.name] += 1
        if re.findall(rb'\w+', text.value.lower()) != b'the quick brown fox jumps over the lazy dog'.split():
            failures[self.name] += 1
        observed = probe.boardCount()
        time.sleep(.20)
        assert probe.boardCount()==observed, 'unexpected pasteboard changes'
        t = self.stages(pos)
        if 'pcm-verified' not in t:
            pcm_failures[self.name] += 1
        assert children(self.p.pid)==[self.helper]
        workers, = [int(key.split('-')[-1]) for key in t if key.startswith('whisper-workers-')]
        self.worker_counts.append(workers)
        inference = (t['helper-inference-end']-t['helper-inference-start'])*scale/1e6
        total = (rendered-t['stop-enter'])*scale/1e6
        request = (t['inference-finished']-t['inference-start'])*scale/1e6
        row = [self.ready,inference,request-inference,total-request,total,total-inference]
        assert min(row) >= 0
        self.rows.append(row)
        section = self.log.read_bytes()[pos:]
        assert section.count(b'LightTTS trace: fixture-command ') == (0 if distributed else 2)
        required = b'legacy-finished' if self.name == 'main' else b'clipboard-verified'
        for stage in [b'recording-start-request', b'fixture-eof', b'stop-enter', required]:
            assert section.count(b'LightTTS trace: ' + stage + b' ') == 1
        return text.value

    def stages(self,pos):
        return {k:int(v) for k,v in re.findall(r'LightTTS trace: ([\w-]+) mach=(\d+)',
                self.log.read_bytes()[pos:].decode(errors='ignore'))}

    def quit(self):
        self.p.terminate()
        self.p.wait(timeout=10)
        self.p.stdin.close()
        deadline = clock()+10
        while self.helper:
            try:
                os.kill(self.helper,0)
            except ProcessLookupError:
                break
            assert clock()<deadline, 'previous helper still present after app exit'
            time.sleep(.02)


cold = {'main':[], 'candidate':[]}
failures = dict.fromkeys(cold,0)
changed = dict.fromkeys(cold,0)
pcm_failures = dict.fromkeys(cold,0)
reference = reference_output('main')
assert reference == reference_output('candidate'), 'different direct inference content'
cold_count = 12
report('cold samples per version', cold_count)
for i in range(cold_count):
    pair = {}
    for name in list(cold)[::1 if i%2==0 else -1]:
        app = App(name)
        app.take()
        report(name+' cold PCM/text/word failures so far',[pcm_failures[name],changed[name],failures[name]])
        cold[name].append(app.rows.pop())
        report(name+' cold app/helper CPU ms',[round(row[0],3) for row in app.sample()])
        assert app.worker_counts == [3], 'unexpected first-call scheduling'
        if i < cold_count - 1:
            app.quit()
        else:
            pair[name]=app
for name,rows in cold.items():
    report(name+' cold ready,inference,service-overhead,other,render,noninference ms',percentiles(rows))
starts = {k:a.sample() for k,a in pair.items()}
monitors = [threading.Thread(target=a.sample_memory,daemon=True) for a in pair.values()]
for monitor in monitors:
    monitor.start()
for i in range(20):
    for app in list(pair.values())[::1 if i%2==0 else -1]:
        app.take()
for app in pair.values():
    app.sampling.set()
for monitor in monitors:
    monitor.join()
report('word-check failures',failures)
report('PCM mismatches',pcm_failures)
report('direct helper vs rendered mismatches',changed)
for name,app in pair.items():
    report(name+' observed first and warm worker counts',app.worker_counts)
    assert app.worker_counts == [3] + [3 if name == 'main' else 2]*20
    report(name+' sampled concurrent peak MiB',app.peak)
    report(name+' warm ready,inference,service-overhead,other,render,noninference ms',percentiles(app.rows))
    report(name+' per input minute CPUms,irq,pkg,mJ,endMiB,maxMiB app/helper/sum',
           measurements(starts[name],app.sample(),60/(duration*len(app.rows))))
    assert app.log.read_bytes().count(b'LightTTS trace: helper-inference-end ') == 21
    assert app.log.read_bytes().count(b'LightTTS trace: model-load-start ') == 1
# One uninterrupted interval for each process. No polling inside this interval.
control = subprocess.Popen(['/bin/sleep','610'])
time.sleep(.25)
floor = usage(control.pid)
starts = {k:a.sample() for k,a in pair.items()}
t0 = clock()
time.sleep(600)
ends = {k:a.sample() for k,a in pair.items()}
report('idle seconds',clock()-t0)
report('sleep control delta', measurements([floor],[usage(control.pid)])[0])
control.terminate()
control.wait()
for name,app in pair.items():
    assert children(app.p.pid)==[app.helper]
    report(name+' idle CPUms,irq,pkg,mJ,endMiB,maxMiB app/helper/sum',measurements(starts[name],ends[name]))
# Exercise the original distributed control on both established processes too.
for name,app in pair.items():
    app.take(distributed=True)
    report(name+' distributed control PCM/text/word cumulative errors',
           [pcm_failures[name], changed[name], failures[name]])
    app.quit()

assert not any(pcm_failures.values()), 'not all model inputs match'
assert not any(changed.values()), 'rendered output differs from full direct helper output'
assert not any(failures.values()), 'incomplete or extra words vs synthetic script'
