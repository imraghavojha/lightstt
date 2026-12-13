"""Compare predecessor lock behavior with the asynchronous completion handoff."""
from pathlib import Path
import os, re, shutil, subprocess, sys
assert __debug__
if len(sys.argv)==2:
    # Source preparation only. Never patch the product checkout.
    target = Path(sys.argv[1]) / 'Sources/LightTTS'
    assert target.resolve() != Path(__file__).resolve().parents[2] / 'Sources/LightTTS'
    src = Path(sys.argv[1])/'Sources/LightTTS'
    def edit(file, old, new, plus=''):
        p=src/file
        s=p.read_text()
        assert s.count(old)==1,old
        p.write_text(s.replace(old,new)+plus)
    shutil.copy('Tests/Hosted/CaptureStress.swift',src)
    edit('LightTTSApp.swift','delegate?.catalogDidLoad()', '''delegate?.catalogDidLoad()
            if let controller { Task { @MainActor in await CaptureStress.run(controller) } }''')
    edit('AppController.swift','await AVCaptureDevice.requestAccess(for: .audio)',
        'AVCaptureDevice.authorizationStatus(for: .audio) == .authorized','''
extension AppController {
    var observedDevice: UInt32? { input.route?.device }
    var observedSignal: InputHealth.Signal? { input.signal }
}
''')
    edit('AudioCapture.swift','    private var broken = false','''    private var broken = false
    private let captureNumber = CaptureStress.shared.begin()
    private var drains = 0''')
    edit('AudioCapture.swift','        source.drain { buffer in','''        drains += 1
        source.drain { buffer in
            CaptureStress.shared.work(captureNumber,drains)''')
    edit('AudioCapture.swift','        let result = samples','''        CaptureStress.shared.finished(captureNumber,frames:samples.count,broken:broken)
        let result = samples''')
    hal='Platform/macOS/Capture/HALInput.swift'
    if 'private var retired' in (src/hal).read_text():
        edit(hal,'                retired = true','''                retired = true
                defer {
                    CaptureStress.shared.stopped(verifiedStopped)
                }''')
    sys.exit()

assert os.environ['RUNNER_ENVIRONMENT']=='github-hosted'
assert os.environ['GITHUB_ACTIONS']=='true' and sys.platform == 'darwin'
def prop(name):
    return subprocess.run(['sysctl','-n',name],capture_output=True).stdout.strip()
assert prop('hw.model').startswith(b'VirtualMac') or prop('kern.hv_vmm_present')==b'1'
faults=[]
for mode in ([1] if sys.argv[2]=='old' else [1,2,3,4]):
    env=dict(os.environ, VIRTUAL_RUNNER='yes', OLD='yes' if sys.argv[2]=='old' else 'no',
             STALL_KIND=str(mode),LIGHTTTS_TEST_MODEL='uninstalled')
    r = subprocess.run([sys.argv[1],'--ui-fixture','-soundEffects','Off','-recordingSound','None',
        '-increaseMicVolume','NO','-recordingWindow','Mini'],capture_output=True,env=env,timeout=100)
    names=[]
    for line in r.stdout.splitlines():
        if re.fullmatch(rb'LAB stress\.[a-z]+ [0-9, \[\]]+',line):
            print(line.decode(),flush=True)
            names.append(line.split()[1])
    if r.returncode != 0 or names!=[b'stress.action',b'stress.recovered']:
        faults.append([mode,r.returncode])
assert not faults, faults
