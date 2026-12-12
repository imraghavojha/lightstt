"""Only stage costs, counts and timestamp gaps. Some controls isolate a single cost."""
import json
import os
import re
import sys
from pathlib import Path

assert os.environ['RUNNER_ENVIRONMENT']=='github-hosted'
if len(sys.argv)==2:
    app=Path(sys.argv[1])/'Sources/LightTTS'
    def tweak(file, before, after):
        path=app/file
        data=path.read_text()
        assert data.count(before)==1, before
        path.write_text(data.replace(before,after))

    unit='Platform/macOS/Capture/HALInput.swift'
    tweak(unit, '    private var callbacks = 0','''    private var callbacks = 0
    private var next:Double?
    private var gaps=0
    private var missing=0
    private var ticks:UInt64=0
    private var renderCost:UInt64=0
    private var calls=0
    private var samples=0
    private var invalid=0
    func totals() -> [Int] { [calls,samples,gaps,missing,invalid,Int(ticks/1000),Int(renderCost/1000)] }''')
    tweak(unit,'        let status = packets.write { pcm in','''        let begin=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        let status = packets.write { pcm in
            calls+=1
            samples+=Int(frames)
            if time.pointee.mFlags.contains(.sampleTimeValid) {
                let stamp=time.pointee.mSampleTime
                if let next,abs(stamp-next)>0.01 {gaps+=1;missing+=Int(abs(stamp-next))}
                next=stamp+Double(frames)
            } else {invalid+=1}
            defer {ticks+=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)-begin}''')
    tweak(unit,'            guard AudioUnitRender(unit, flags, time, bus, frames, buffers) == noErr else {','''            let before=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
            let status=AudioUnitRender(unit,flags,time,bus,frames,buffers)
            renderCost+=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)-before
            guard status == noErr else {''')
    tweak(unit,'    func seal() -> Bool { render.packets.seal() }','''    func seal() -> Bool { render.packets.seal() }
    var totals:[Int] { [Int(format.sampleRate),Int(format.channelCount)]+render.totals() }''')
    tweak(unit,'stride = Int(min(1_000_000, format.sampleRate * 0.06))',
          'stride = Int(min(1_000_000, format.sampleRate * (InputCost.mode=="batch" ? 0.1 : 0.06)))')
    tweak(unit,'batch = max(1, slots / 3)','batch = max(1, InputCost.mode=="batch" ? slots/2 : slots/3)')
    tweak('InputCost.swift','enum InputCost {','''enum InputCost {
    static let mode=ProcessInfo.processInfo.environment["STAGE_MODE"]!''')
    tweak('AudioCapture.swift','    private func drainLocked() -> Float? {','''    private var drainCost:UInt64=0
    private var packets=0
    private var signals=0
    private var notified=0
    private func drainLocked() -> Float? {
        let begin=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        defer {drainCost+=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)-begin}
        signals+=1''')
    tweak('AudioCapture.swift','        source.drain { buffer in','''        source.drain { buffer in
            packets+=1''')
    tweak('AudioCapture.swift','        else if let level { onLevel(level) }','''        else if let level {
            if InputCost.mode=="heartbeat" && level==0 && signals%6 != 1 {return}
            notified+=1
            onLevel(InputCost.mode=="motion" ? Float(notified%12)/12 : level)
        }''')
    tweak('AudioCapture.swift','        InputCost.event(5, samples.count);','''        precondition(!broken)
        print("LAB breakdown",source!.totals+[packets,signals,notified,Int(drainCost/1000)])
        InputCost.event(5, samples.count);''')
    sys.exit()

code=Path(__file__).with_name('live-cost.py').read_text()
code=code[code.index('from resources import'):]
code=code.replace("for i, name in enumerate(['main', 'candidate', 'candidate', 'main'] * 2):","""controls=['original','motion','heartbeat','batch']
for i,name in enumerate(controls+controls[::-1]):
    env['STAGE_MODE']=name
    costs=None""")
code=code.replace("'yes' if i < 4 else 'no'","'yes'").replace("'./' + name","sys.argv[1]")
code=code.replace('                    if re.fullmatch',"""                    if re.fullmatch(rb'LAB breakdown \\[[0-9, ]+\\]\\n',line):
                        costs=json.loads(line.split(b' ',2)[2])
                        report('cost.'+name,costs)
                    if re.fullmatch""")
code=code.replace('marks[n] + 60','marks[n] + 30').replace('59.95 <= elapsed <= 61','29.95 <= elapsed <= 31')
code=code.replace('assert p.wait(timeout=8) == 0','''assert p.wait(timeout=8) == 0
        assert costs and costs[2]==costs[9] and abs(16000*costs[3]/costs[0]-received)<2, (name,costs,received)''')
code=code.replace('pin=i < 4','pin=True')
import subprocess, selectors, time
exec(compile(code,'<paired-clock>','exec'))
