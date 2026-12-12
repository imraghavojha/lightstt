import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

assert os.environ['RUNNER_ENVIRONMENT']=='github-hosted'
if len(sys.argv)==2:
    app=Path(sys.argv[1])/'Sources/LightTTS'
    shutil.copy('Tests/Hosted/RouteExercise.swift',app)
    def edit(file, old, new, plus=''):
        path=app/file
        code=path.read_text()
        assert code.count(old)==1
        path.write_text(code.replace(old,new)+plus)
    edit("LightTTSApp.swift",'delegate?.catalogDidLoad()', '''delegate?.catalogDidLoad()
            if let controller { Task { @MainActor in await RouteExercise.run(controller, menu: menu) } }''')
    edit('AppController.swift','await AVCaptureDevice.requestAccess(for: .audio)',
        'AVCaptureDevice.authorizationStatus(for: .audio) == .authorized','''
extension AppController {
    var observedDevice: UInt32? { input.route?.device }
    var observedSignal: InputHealth.Signal? { input.signal }
}
''')
    edit('Views/MenuBar/MenuBarController.swift','    private func microphoneItem() -> NSMenuItem {','''    func realMicrophones() -> NSMenu { microphoneItem().submenu! }
    private func microphoneItem() -> NSMenuItem {''')
    edit('AudioCapture.swift','        let result = samples','        FrameCount.shared.record(samples.count)\n        let result = samples')
    edit('InputDevices.swift', 'guard status == noErr, matches(engine, expected: route) else {', """var readback: AudioDeviceID = 0
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let read = AudioUnitGetProperty(unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0, &readback, &size)
        let base = AudioSettings.device(for: "", scope:kAudioDevicePropertyScopeInput)
        RouteExercise.trace("select", [Int(status),Int(read),device == base ? 1 : 0,device == readback ? 1 : 0,readback == base ? 1 : 0])
        guard status == noErr, matches(engine, expected: route) else {""")
    edit('AudioCapture.swift','        try engine.start()',"""        do { try engine.start() } catch {
            RouteExercise.trace("startError",[(error as NSError).code])
            throw error
        }
        RouteExercise.trace("postStart", [engine.isRunning ? 1 : 0, node.outputFormat(forBus: 0) == format ? 1 : 0, InputDevice.matches(engine, expected: expected) ? 1 : 0])""")
    edit('AudioCapture.swift','                if self.interrupt() { disconnected() }',"""                RouteExercise.trace("interruption",[self.engine.isRunning ? 1 : 0,self.engine.inputNode.outputFormat(forBus:0)==format ? 1 : 0, InputDevice.matches(self.engine, expected:expected) ? 1 : 0])
                if self.interrupt() { disconnected() }""")
    edit('AudioCapture.swift','            if failed { disconnected() }', '''            if failed {
                RouteExercise.trace("conversion",[buffer.format == format ? 1 : 0])
                disconnected()
            }''')
    edit('AudioCapture.swift','        guard let stream = MicrophoneStream(format) else {',"""        RouteExercise.trace("format",[format.sampleRate > 0 ? 1 : 0,format.channelCount > 0 ? 1 : 0])
        guard let stream = MicrophoneStream(format) else {""")
    sys.exit()
def prop(name):
    return subprocess.run(['sysctl','-n',name],capture_output=True).stdout.strip()
virtual=prop('hw.model').startswith(b'VirtualMac') or prop('kern.hv_vmm_present')==b'1'
env=dict(os.environ,VIRTUAL_RUNNER='yes' if virtual else 'no', LIGHTTTS_TEST_MODEL='uninstalled')
r=subprocess.run([sys.argv[2],'--ui-fixture','-soundEffects','Off','-recordingSound','None',
    '-increaseMicVolume','NO','-recordingWindow','Mini'],capture_output=True,env=env,timeout=120)
total=None
for line in r.stdout.splitlines():
    if re.fullmatch(rb'LAB route\.[a-zA-Z]+ \[[0-9, -]+\]',line):
        print(line.decode())
        if b'.total' in line:
            total=json.loads(line.split(b' ',2)[2])
assert r.returncode==0 and total==[12,0], ('route exercise',r.returncode)
