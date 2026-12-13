"""Only stage costs, counts and timestamp gaps. Some controls isolate a single cost."""
import json
import os
import re
import sys
from pathlib import Path

assert __debug__
if len(sys.argv)==2:
    # Source preparation only. Never patch the product checkout.
    target = Path(sys.argv[1]) / 'Sources/LightTTS'
    assert target.resolve() != Path(__file__).resolve().parents[2] / 'Sources/LightTTS'
    app=Path(sys.argv[1])/'Sources/LightTTS'
    def tweak(file, before, after):
        path=app/file
        data=path.read_text()
        assert data.count(before)==1, before
        path.write_text(data.replace(before,after))

    unit='Platform/macOS/Capture/HALInput.swift'
    tweak(unit, '    private var first = true','''    private var first = true
    private var next:Double?
    private var gaps=0
    private var missing=0
    private var ticks:UInt64=0
    private var renderCost:UInt64=0
    private var calls=0
    private var samples=0
    private var invalid=0
    private var position=0
    private var skipped=0
    private var lastHost:UInt64?
    private var lastFrames=0
    private var hostDelta=0
    private var hostFrames=0
    private var timedGaps=0
    private var errors=0
    private var overflow=0
    func totals() -> [Int] { [calls,samples,gaps,missing,invalid,Int(ticks/1000),Int(renderCost/1000)] }
    var extra:[Int] { [position,skipped,errors,overflow,hostDelta,hostFrames,timedGaps,clock.advanced ? 1:0,clock.reversed ? 1:0] }''')
    tweak(unit,'        let status = packets.append { block in','''        let begin=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        let status = packets.append { block in
            calls+=1
            samples+=Int(frames)
            if time.pointee.mFlags.contains(.sampleTimeValid) {
                let stamp=time.pointee.mSampleTime
                if let next,abs(stamp-next)>0.01 {gaps+=1;position=calls;if stamp<next {skipped+=1};missing+=Int(abs(stamp-next))
                    if let lastHost, time.pointee.mFlags.contains(.hostTimeValid), time.pointee.mHostTime>lastHost {
                        hostDelta+=Int(AudioConvertHostTimeToNanos(time.pointee.mHostTime-lastHost))
                        hostFrames+=lastFrames
                        timedGaps+=1
                    }
                }
                lastHost=time.pointee.mFlags.contains(.hostTimeValid) ? time.pointee.mHostTime : nil
                lastFrames=Int(frames)
                next=stamp+Double(frames)
            } else {invalid+=1}
            defer {ticks+=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)-begin}''')
    pull = 'AudioUnitRender(unit, flags, time, bus, frames, buffers)'
    tweak(unit,pull,'''let before=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
                let status=AudioUnitRender(unit,flags,time,bus,frames,buffers)
                renderCost+=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)-before
                if status != noErr {errors+=1}
                return status''')
    push = 'InputPlanes.copy(buffer, to: destination, frames: frames)'
    if push in (app/unit).read_text():
        tweak(unit,push, '''let before=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
            let status=InputPlanes.copy(buffer, to: destination, frames: frames)
            renderCost+=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)-before
            if status != noErr {errors+=1}
            return status''')
    tweak(unit,'        case .failed:\n            signal.or(data: 2)','''        case .failed:
            overflow+=1
            signal.or(data:2)''')
    tweak(unit,'    func seal() -> Bool {','''    var totals:[Int] { [Int(format.sampleRate),Int(format.channelCount)]+render.totals() }
    var extra:[Int] {render.extra}
    func seal() -> Bool {''')
    tweak('InputCost.swift','enum InputCost {','''enum InputCost {
    static let mode=ProcessInfo.processInfo.environment["STAGE_MODE"]!''')
    tweak('AudioCapture.swift','    private func drainBuffers() -> Float? {','''    private var drainCost:UInt64=0
    private var packets=0
    private var signals=0
    private var notified=0
    private func drainBuffers() -> Float? {
        let begin=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        defer {drainCost+=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)-begin}
        signals+=1
        if InputCost.mode=="stall" && signals==30 {Thread.sleep(forTimeInterval:0.44)}''')
    tweak('AudioCapture.swift','        source.drain { buffer in','''        source.drain { buffer in
            packets+=Int(buffer.frameLength)
            if InputCost.mode=="overload" && signals==30 {Thread.sleep(forTimeInterval:0.44)}''')
    tweak('AudioCapture.swift','        } else if let level { onLevel(level) }','''        } else if let level {
            if InputCost.mode=="heartbeat" && level==0 && signals%6 != 1 {return}
            notified+=1
            onLevel(InputCost.mode=="motion" ? Float(notified%12)/12 : level)
        }''')
    tweak('AudioCapture.swift','        InputCost.event(5, samples.count);','''        if let source {
            print("LAB breakdown",source.totals+[packets,signals,notified,Int(drainCost/1000),broken ? 1:0]+source.extra)
            fflush(stdout)
        }
        precondition(!broken)
        InputCost.event(5, samples.count);''')
    tweak('AppController.swift','        Diagnostics.shared.record(.failure)',"""        if text.contains("disconnected") { print("LAB problem 1") }
        else if text.contains("delivering") { print("LAB problem 2") }
        else { print("LAB problem 3") }
        fflush(stdout)
        Diagnostics.shared.record(.failure)""")
    sys.exit()

assert os.environ['RUNNER_ENVIRONMENT']=='github-hosted'
assert os.environ['GITHUB_ACTIONS']=='true' and sys.platform == 'darwin'

import subprocess, selectors, time
from resources import sample, delta, rounded, report

def prop(name):
    return subprocess.run(['sysctl', '-n', name], capture_output=True).stdout.strip()

assert prop('hw.model').startswith(b'VirtualMac') or prop('kern.hv_vmm_present') == b'1'
env = dict(os.environ, VIRTUAL_RUNNER='yes', LIGHTTTS_TEST_MODEL='uninstalled')
controls=['original','motion','heartbeat','stall']
failures=[]
for i,name in enumerate(controls+controls[::-1]):
    env['STAGE_MODE']=name
    costs=None
    report('control.begin',[i,name])
    env['PIN_INPUT'] = 'yes'
    p = subprocess.Popen([sys.argv[1], '--ui-fixture', '-soundEffects', 'Off', '-recordingSound', 'None',
                          '-increaseMicVolume', 'NO', '-recordingWindow', 'Mini'],
                         stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, bufsize=0, env=env)
    try:
        marks, counters = {}, {}
        with selectors.DefaultSelector() as selector:
            selector.register(p.stdout, selectors.EVENT_READ)
            for n in range(1, 8):
                deadline = time.monotonic() + (70 if n == 4 else 20)
                while True:
                    assert selector.select(max(0, deadline - time.monotonic())), ('timeout', name, n)
                    line = p.stdout.readline()
                    assert line, ('early exit', name, n, p.poll())
                    if re.fullmatch(rb'LAB breakdown \[[0-9, ]+\]\n',line):
                        costs=json.loads(line.split(b' ',2)[2])
                        report('cost.'+name,costs)
                    if re.fullmatch(rb'LAB problem [0-9]+\n',line):
                        report('problem.'+name,int(line.split()[-1]))
                    if re.fullmatch(rb'LAB live [1-7] [0-9]+\n', line):
                        break
                stage, frames = map(int, line.split()[2:4])
                assert stage == n, ('unexpected state', name, n, stage)
                marks[n], counters[n] = time.monotonic(), sample(p.pid)
                if n in (1, 3, 4):
                    assert subprocess.run(['pgrep', '-P', str(p.pid)], capture_output=True).returncode == 1
                if n == 2:
                    aggregate = frames
                    assert not aggregate or (i >= 4 and name == 'main')
                if n == 3:
                    time.sleep(max(0, marks[n] + 30 - time.monotonic()))
                    p.stdin.write(bytes([84]))
                if n == 5:
                    received = frames
        assert p.wait(timeout=8) == 0
        assert costs and costs[3]==costs[9] and abs(16000*costs[3]/costs[0]-received)<2, (name,costs,received)
        assert costs[13] == 0 and costs[16:18] == [0,0]
        assert costs[21:] == [int(costs[4]>costs[15]),int(costs[15]>0)]
        if costs[4]>0 and costs[20]==costs[4]:
            report("gap."+name,[costs[4],costs[5],round(costs[18]*costs[0]/1e9-costs[19],2)])
        elapsed = marks[4] - marks[3]
        report('live.interval', [i, round(elapsed, 4), received])
        assert 29.95 <= elapsed <= 31, (elapsed, received)
        assert abs(received / 16000 - elapsed) < .35, ('missing frames', name, received)
        report('live.' + name, dict(run=i, pin=True, aggregate=aggregate, frames=received, seconds=round(elapsed, 3),
            initial=rounded(counters[1]), opening=delta(counters[1], counters[3]),
            opening_ms=round(1000*(marks[3]-marks[1]), 3),
            active=delta(counters[3], counters[4], 60 / elapsed),
            stopping=delta(counters[4], counters[6]), stopped=delta(counters[6], counters[7]),
            whole=delta(counters[1], counters[7])))
    except Exception as e:
        report('failure.'+name,[i,n,type(e).__name__,p.poll()])
        failures.append(e)
        if p.poll() is not None:
            for line in p.stdout.readlines():
                if re.fullmatch(rb'LAB (breakdown|problem|live) [0-9, \[\]]+\n',line):
                    report('fault.observation',line.strip().decode())
    finally:
        if p.poll() is None:
            p.kill()
            p.wait()

        trace = p.stderr.read()
        report('exit.'+name, [p.returncode,[int(m) for m in re.findall(rb'\.swift:([0-9]+)',trace)[:4]]])
if failures: raise failures[0]
