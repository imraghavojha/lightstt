"""Observe synthetic speech through complete packaged processes, including real archive writes."""
from collections import defaultdict
import ctypes as c
import json
import os
from pathlib import Path
import re
import select
import statistics
import subprocess
import sys
import tempfile
import threading
import time

from measurements import COMPLETIONS, manifest, require_completion, schedule
from calibration import check, measure
from resources import cpu_unit, columns, delta, probe, report, rounded, sample, summary, timebase

probe.displayText.restype = c.c_uint64
clock = time.monotonic
names = sys.argv[1:]
original = os.getenv('LAB_ORIGINAL_PACING') == '1'
external = os.getenv('LAB_VISIBLE') == '1'
receiver = None
assert (len(names) >= 2 or original) and set(names) <= {'main', 'previous', 'verification', 'candidate', 'twin'}
clips = ['brief', 'short', 'medium', 'long']
duration = {key: Path(key + '.pcm').stat().st_size / 64000 for key in clips}
model = dict(id='parakeet-v3', name='Parakeet TDT 0.6B v3', engine='parakeet', version='v3')
if external and Path('source-revisions.json').is_file():
    report('manifest', manifest(names))
    controls = measure(probe)
    check(controls, cpu_unit)
    report('calibration', controls)
report('audio_seconds', duration)


assert "MallocLargeCache" not in os.environ and "MallocSpaceEfficient" not in os.environ
policies = {name: Path(name + '.policy').read_text().strip() for name in names}
assert set(policies.values()) <= {'uncached', 'inherited'}
report('helper_policy', policies)


def independent(name):
    reader, writer = os.pipe()
    env = dict(os.environ, LIGHTTTS_REPLY_FD=str(writer))
    if policies[name] == 'uncached':
        env['MallocLargeCache'] = '0'
    output = {}
    with os.fdopen(reader, 'rb') as replies:
        engine = subprocess.Popen([f'./{name}.app/Contents/Helpers/LightTTSEngine'],
                                  stdin=subprocess.PIPE, pass_fds=(writer,), env=env,
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.close(writer)

        def request(key, action, **fields):
            engine.stdin.write(json.dumps(dict(id=key, action=action, **fields)).encode() + b'\n')
            engine.stdin.flush()
            assert select.select([replies], [], [], 120)[0], 'reference timeout'
            result = json.loads(replies.readline())
            assert result['id'] == key and not result.get('error'), 'standalone helper failed'
            return result.get('text')

        try:
            time.sleep(.5)
            empty = sample(engine.pid)
            start = clock()
            request('first', 'warm', model=model)
            loaded = sample(engine.pid)
            report(name + '.helper_load_wall_ms', round((clock()-start)*1000, 3))
            report(name + '.helper_empty', rounded(empty))
            report(name + '.helper_loaded', rounded(loaded))
            report(name + '.load_increment', rounded([loaded[i]-empty[i] for i in (4, 6)]))
            for key in clips + ['silence']:
                value = request(key, 'transcribe', audio=str(Path(key + '.pcm').resolve()))
                if key == 'silence':
                    assert not (value or '').strip(), 'nonempty output on digital silence'
                else:
                    assert value and value.strip(), 'empty reference for generated speech'
                    output[key] = value.encode()
                report(name + '.helper_after_' + key, rounded(sample(engine.pid)))
            engine.stdin.close()
            assert engine.wait(timeout=10) == 0
        finally:
            if engine.poll() is None:
                engine.kill()
                engine.wait(timeout=10)
    return output


def children(pid):
    result = subprocess.run(['pgrep', '-P', str(pid)], stdout=subprocess.PIPE)
    assert result.returncode in (0, 1)
    return list(map(int, result.stdout.split()))


def add(rows):
    return rounded(map(sum, zip(*rows)))


def usage(before, after, scale=1):
    rows = [delta(a, b, scale) for a, b in zip(before, after)]
    return rows + [add(rows)]


class App:
    def __init__(self, name):
        self.name = name
        self.bundle = ('com.lighttts.measure.' + name).encode()
        self.folder = Path(tempfile.mkdtemp(dir=Path.cwd()))
        self.log = self.folder / 'app.log'
        self.marker = self.folder / 'ready'
        self.history = self.folder / 'history.json'
        self.counter = 0
        self.helper = None
        self.sample_error = None
        self.stop_sampling = threading.Event()
        self.peaks = [0., 0.]
        self.set_clip('short')
        env = dict(os.environ, LIGHTTTS_TEST_AUDIO=str(self.folder / 'input.wav'),
                   LIGHTTTS_CONTROL_PCM=str(self.folder / 'input.pcm'), LAB_HISTORY=str(self.folder),
                   LIGHTTTS_TEST_PASTE='1', LIGHTTTS_TEST_MODEL='parakeet-v3',
                   LIGHTTTS_LAUNCH_MARKER=str(self.marker), LIGHTTTS_TRACE='1')
        if receiver:
            env['LAB_RECEIVER_PID'] = str(receiver.pid)
        self.launch = clock()
        with self.log.open('xb') as file:
            self.process = subprocess.Popen([f'./{name}.app/Contents/MacOS/LightTTS',
                '-modelIdleTimeoutSeconds', '300', '-soundEffects', 'Off'],
                stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=file, env=env)
        self.until(self.marker.exists, 'launch', 40)
        self.ready = (clock() - self.launch) * 1000

    def set_clip(self, key):
        for suffix in ('.wav', '.pcm'):
            target = self.folder / ('input' + suffix)
            swap = self.folder / 'swap'
            swap.symlink_to(Path(key + suffix).resolve())
            swap.replace(target)

    def command(self, key):
        self.process.stdin.write(key)
        self.process.stdin.flush()

    def sample(self):
        return [sample(self.process.pid), sample(self.helper)]

    def watch(self):
        try:
            while not self.stop_sampling.wait(.025):
                total = add(self.sample())
                self.peaks = [max(last, total[i]) for last, i in zip(self.peaks, (4, 6))]
        except Exception as error:
            self.sample_error = error

    def trace(self, offset=0):
        with self.log.open('rb') as source:
            source.seek(offset)
            return [(key.decode(), int(tick)) for key, tick in re.findall(
                rb'LightTTS trace: ([a-z0-9-]+) mach=(\d+)', source.read())]

    def until(self, condition, stage, timeout, interval=.01):
        deadline = clock() + timeout
        while not condition():
            if self.process.poll() is not None or clock() > deadline:
                trace = self.trace()
                base = dict(trace).get('recording-start-request', trace[0][1]) if trace else 0
                report(self.name + '.stages', [(k, round((tick-base)*timebase/1e6,3)) for k,tick in trace[-32:]])
                raise RuntimeError('app exited or timed out at ' + stage)
            time.sleep(interval)

    def history_matches(self, key):
        if not self.history.exists():
            return False
        entries = json.loads(self.history.read_bytes())
        assert len(entries) <= self.counter, 'duplicate history'
        if len(entries) != self.counter:
            return False
        item = entries[0]
        assert item['text'].encode() == reference[key] and item['waveform'], 'wrong history text or missing waveform'
        recorded = self.folder / 'Recordings' / item['audioFile']
        assert recorded.read_bytes()[44:] == Path(key + '.pcm').read_bytes(), 'wrong history samples'
        assert len({entry['id'] for entry in entries}) == len(entries)
        return True

    def take(self, key='short', distributed=False, start_idle=False):
        self.set_clip(key)
        if receiver:
            receiver.prepare(reference[key])
        else:
            text = c.create_string_buffer(16384)
            probe.displayText(-1, text, len(text))
            count = probe.boardCount()
        offset = self.log.stat().st_size
        fire = (lambda: probe.toggle(self.bundle)) if distributed else (lambda: self.command(b'T'))
        fire()
        time.sleep(duration[key])
        self.until(lambda: 'fixture-eof' in dict(self.trace(offset)), 'last frame', 45)
        if self.helper is None:
            self.helper, = children(self.process.pid)
        if receiver:
            receiver.arm()
        stop_requested = clock()
        fire()
        rendered = 0

        def display():
            nonlocal rendered
            rendered = probe.displayText(count, text, len(text))
            return rendered

        if receiver:
            try:
                rendered = receiver.expect('visible')
                first_display = clock()
                if start_idle:
                    # The last delivery of each app happens at a different time.
                    # Preserve both the individual timeline (including cleanup)
                    # and the common fully quiescent interval.
                    self.visible_start = (first_display, self.sample())
                assert receiver.expect('restored',b'C') == receiver.count
            except Exception:
                report(self.name+'.receiver_failure',[t for t,_ in self.trace(offset)])
                raise
            self.until(lambda: any(t in COMPLETIONS for t, _ in self.trace(offset)), 'post-delivery', 20)
        else:
            self.until(display, 'delivery', 150, .001)
            first_display = clock()
            assert text.value == reference[key], 'control and direct helper differ'
            final_count = probe.boardCount()
        self.counter += 1
        self.until(lambda: self.history_matches(key), 'archive', 30, .02)
        time.sleep(.25)
        if not receiver:
            assert probe.boardCount() == final_count, 'duplicate clipboard writes'
        assert children(self.process.pid) == [self.helper], 'unexpected child lifetime'
        trace = self.trace(offset)
        tags = [k for k, _ in trace]
        assert tags.count('fixture-command') == (0 if distributed else 2)
        require_completion(tags, self.name, receiver is not None)
        for stage in ('recording-start-request', 'fixture-eof', 'stop-enter',
                      'helper-inference-start', 'helper-inference-end', 'pcm-verified'):
            assert tags.count(stage) == 1, 'missing or duplicate ' + stage
        assert 'pcm-mismatch' not in tags
        assert [k for k in tags if k.startswith('heap-')] == ['heap-' + policies[self.name]]
        t = dict(trace)
        pacing = (t['fixture-eof'] - t['fixture-source-start']) * timebase / 1e6
        if original or self.counter == 1 or key == 'long':
            report(self.name + '.pacing_ms', [round(duration[key]*1000, 3), round(pacing, 3)])
        inference = (t['helper-inference-end'] - t['helper-inference-start']) * timebase / 1e6
        visible = (rendered - t['stop-enter']) * timebase / 1e6
        service = (t['inference-finished'] - t['inference-start']) * timebase / 1e6
        assert 'panel-ordered-front' in t and tags.count('fixture-start-panel') == 1
        assert t['recording-start-request'] <= t['fixture-start-panel'] <= t['fixture-source-start']
        popup = (t['fixture-start-panel'] - t['recording-start-request']) * timebase / 1e6
        row = [inference, service - inference, visible - service, visible - inference,
               visible, (first_display - stop_requested) * 1000, popup]
        if receiver:
            assert tags.count('fixture-post') == 1
            row.extend([(t['fixture-post']-t['inference-finished'])*timebase/1e6,
                        (rendered-t['fixture-post'])*timebase/1e6])
        assert min(row) >= 0
        if self.counter == 1:
            row.extend([self.ready, (first_display - self.launch) * 1000])
        return rounded(row)

    def unload(self):
        self.command(b'U')
        self.until(lambda: not children(self.process.pid), 'helper exit', 20, .04)
        assert 'fixture-unload' in dict(self.trace())
        self.helper = None

    def quit(self):
        self.command(b'Q')
        self.process.stdin.close()
        try:
            assert self.process.wait(timeout=20) == 0
        except subprocess.TimeoutExpired:
            report(self.name + '.quit_stages', [key for key, _ in self.trace()[-14:]])
            self.process.kill()
            self.process.wait(timeout=10)
            raise
        deadline = clock() + 10
        while self.helper:
            try:
                os.kill(self.helper, 0)
            except ProcessLookupError:
                break
            assert clock() < deadline, 'orphaned helper'
            time.sleep(.02)


def rotate(index):
    group = names[index % len(names):] + names[:index % len(names)]
    return group if index // len(names) % 2 == 0 else group[::-1]


def interval(apps, label, seconds, loaded):
    control = subprocess.Popen(['/bin/sleep', str(seconds + 30)])
    time.sleep(.5)
    floor = sample(control.pid)
    def snapshot():
        return {name: app.sample() if loaded else [sample(app.process.pid)] for name, app in apps.items()}
    before = snapshot()
    t = clock()
    milestones = (1, 3, 10, 30, 60, 120, 300) if label == 'idle' else ()
    times = [(t + sec, None) for sec in milestones]
    if receiver and loaded:
        times.extend((app.visible_start[0] + seconds, name) for name,app in apps.items())
    for target, owner in sorted(times, key=lambda item:item[0]):
        time.sleep(max(0.,target-clock()))
        if owner is None:
            snap = snapshot()
            for name in apps:
                report(name + '.quiescent.' + str(int(target-t)), usage(before[name],snap[name]))
        else:
            app = apps[owner]
            at, initial = app.visible_start
            row = app.sample()
            elapsed = clock() - at
            report(owner + '.post_seconds',elapsed)
            assert abs(elapsed-seconds) < 0.5, 'idle timing drift'
            report(owner + '.post',usage(initial,row))
    time.sleep(max(0., t+seconds-clock()))
    after = snapshot()
    report(label + '.seconds', clock() - t)
    report(label + '.floor', delta(floor, sample(control.pid)))
    control.terminate()
    control.wait()
    for name, app in apps.items():
        assert children(app.process.pid) == ([app.helper] if loaded else [])
        report(name + '.' + label, usage(before[name], after[name]))


def experiment():
    cold_count = 24 if receiver else 12 if 'candidate' in names else 6
    stages = ['helper', 'service_overhead', 'app_and_observer', 'outside_inference',
              'stop_to_visible', 'pipe_to_visible', 'start_to_initial_panel']
    if receiver:
        stages += ['reply_to_post','post_to_display']
    report('times_ms', stages + ['ready_cold', 'launch_to_visible_cold'])
    report('resources', [columns, 'app', 'helper', 'sum'])
    cold = defaultdict(list)
    starts = defaultdict(list)
    apps = {}
    for i in range(cold_count):
        for name in rotate(i):
            app = App(name)
            cold[name].append(app.take())
            starts[name].append(app.sample())
            report(name + '.cold.' + str(i), cold[name][-1])
            if i == cold_count - 1:
                apps[name] = app
            else:
                app.quit()
    for name in names:
        report(name + '.cold_ms', summary(cold[name]))
        for index, role in enumerate(['app', 'helper']):
            report(name + '.cold_' + role, summary([pair[index] for pair in starts[name]]))
        report(name + '.cold_total', summary([add(pair) for pair in starts[name]]))

    threads = [threading.Thread(target=app.watch, daemon=True) for app in apps.values()]
    for thread in threads:
        thread.start()
    # Interleave launch order, payloads, and windows above and below the 15 s boundary.
    plan = schedule(receiver is not None)
    warm = {name: defaultdict(list) for name in names}
    charges = {name: defaultdict(list) for name in names}
    memory = defaultdict(list)
    first = {name: app.sample() for name, app in apps.items()}
    for index, key in enumerate(plan):
        for name in rotate(index):
            app = apps[name]
            before = app.sample()
            row = app.take(key, start_idle=(index == len(plan)-1))
            after = app.sample()
            if receiver:
                report(name + '.visible.' + key + '.' + str(index), row)
            charges[name][key].append(usage(before, after))
            warm[name][key].append(row)
            memory[name].append([entry[i] for i in (4, 6) for entry in after])
        if (index + 1) % 5 == 0:
            report('verified_rounds', index + 1)
    end = {name: app.sample() for name, app in apps.items()}
    for app in apps.values():
        app.stop_sampling.set()
    for thread in threads:
        thread.join()
    for name, app in apps.items():
        if app.sample_error:
            raise app.sample_error
        seconds = sum(duration[key] for key in plan)
        report(name + '.active_seconds_of_input', seconds)
        report(name + '.warm_all_ms', summary([r for rows in warm[name].values() for r in rows]))
        for key, rows in warm[name].items():
            report(name + '.warm_' + key + '_ms', summary(rows))
            intervals = charges[name][key]
            scale = 60 / (duration[key] * len(rows))
            report(name + '.per_minute_' + key, [rounded([sum(col)*scale for col in zip(
                *(trial[role][:4] for trial in intervals))]) for role in range(3)])
        report(name + '.active_per_minute', usage(first[name], end[name], 60 / seconds))
        report(name + '.concurrent_peaks', app.peaks)
        report(name + '.footprint_and_rss_after_each_take', memory[name])
        tags = [key for key, _ in app.trace()]
        assert tags.count('model-load-start') == 1 and tags.count('pcm-verified') == len(plan)+1
    interval(apps, 'idle', 600, True)
    for name, app in apps.items():
        report(name + '.after_idle_ms', app.take(distributed=True))
        assert app.counter == len(plan) + 2
        app.unload()
    interval(apps, 'unloaded', 60, False)
    for app in apps.values():
        app.quit()
    report('verified_per_version', dict(cold=cold_count, warm=len(plan), distributed=1,
                                        mismatches=0, archive_errors=0, orphans=0))


if original:
    assert names in (['main'], ['candidate'])
    reference = independent(names[0])
    app = App(names[0])
    try:
        for key in ('short', 'long'):
            report('original_relative_pacing.' + key, app.take(key))
            if key == 'long' and names[0] == 'candidate':
                assert 'fixture-watchdog' not in dict(app.trace())
    finally:
        app.quit()
    sys.exit(0)

reference = independent('main' if 'main' in names else names[0])
for target in names:
    if target != ('main' if 'main' in names else names[0]):
        assert reference == independent(target), 'standalone outputs differ across revisions'
if external:
    from receiver import Receiver
    receiver=Receiver()
    initial=sample(receiver.pid)
    report('endpoint', 'Command-V into separate AppKit receiver')
    try:
        if os.getenv("LAB_WITNESS") == "1":
            assert names == ["twin", "candidate"] and os.environ["LAB_DIAGNOSTICS"] == "1"
            for name in names:
                app = App(name)
                try:
                    app.take()
                    app.take("brief")
                    app.unload()
                finally:
                    app.quit()
            assert receiver.count == 4
        else:
            experiment()
            assert receiver.count==(24+50+1)*len(names)
        report('receiver.totals',[receiver.count,delta(initial,sample(receiver.pid))])
        receiver.close()
    finally:
        if receiver.process.poll() is None:
            receiver.process.kill()
            receiver.process.wait()
else:
    experiment()
