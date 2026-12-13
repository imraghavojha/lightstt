from pathlib import Path
import os
import re
import shutil
import subprocess
import sys
import time
import tempfile
import wave
root=Path(sys.argv[1])
assert __debug__
if len(sys.argv)==2:
    # Source preparation only. Never patch the product checkout.
    target = Path(sys.argv[1]) / 'Sources/LightTTS'
    assert target.resolve() != Path(__file__).resolve().parents[2] / 'Sources/LightTTS'
    app=root/'Sources/LightTTS'
    shutil.copy('Tests/Hosted/SpaceExercise.swift',app)
    hud=app/"Views/Popup/RecordingHUDView.swift"
    with hud.open("a") as f:
        f.write("\n" + Path("Tests/Hosted/MeterExercise.swift").read_text())
    def edit(file, old, new, plus=''):
        path=app/file
        code=path.read_text()
        assert code.count(old)==1
        path.write_text(code.replace(old,new)+plus)
    edit("LightTTSApp.swift",'delegate?.catalogDidLoad()', '''delegate?.catalogDidLoad()
            if let controller { Task { @MainActor in await SpaceExercise.run(controller) } }''')
    edit("AppController.swift",'guard !quitting && !isTestAudio &&','guard !quitting &&','''
extension AppController {
    func installTestShortcuts() -> Bool {
        hotkey.configuredShortcuts = [1: Shortcut(code:79,flags:[]), 2: Shortcut(code:64,flags:[]), 3: Shortcut(code:106,flags:[])]
        if ProcessInfo.processInfo.environment["SPACE_MODE"] == "common" {
            hotkey.configuredShortcuts = [1: Shortcut(code:49,flags:[.option]), 2: Shortcut(code:49,flags:[.option,.shift]), 3: Shortcut(code:53,flags:[])]
        }
        return installHotkey()
    }
    func fixturePress(_ code: CGKeyCode, _ down: Bool) { hotkey.dispatch(code == 79 ? 1 : (code == 64 ? 2 : 3), down) }
    func probePhysicalKey() -> Bool { hotkey.probePhysicalKey() }
    var visibleInActiveSpace: Bool { popup.surfaceVisible }
}
''')
    edit("HotkeyMonitor.swift", '    func dispatch(_ id: UInt32, _ down: Bool) {',
         """    static var suppressRelease: UInt32 = 0
    static var lost = 0
    func probePhysicalKey() -> Bool { held(2) }
    func dispatch(_ id: UInt32, _ down: Bool) {
        if !down && Self.suppressRelease == id {
            Self.suppressRelease = 0
            Self.lost += 1
            return
        }""")
    edit("Views/Popup/PopupPresenter.swift",'    var transparent: Bool {','''    var surfaceVisible: Bool {
        guard visible, let panel else { return false }
        return panel.isOnActiveSpace && panel.occlusionState.contains(.visible)
    }
    var transparent: Bool {''')
    sys.exit()

assert os.environ['RUNNER_ENVIRONMENT']=='github-hosted'
assert os.environ['GITHUB_ACTIONS']=='true' and sys.platform == 'darwin'
with wave.open(str(root/'zero.wav'),'wb') as out:
    out.setparams((1,2,16000,0,'NONE',''))
    out.writeframes(bytes(16000*2*60))
def trial(mode):
    print('mode',mode)
    folder=Path(tempfile.mkdtemp(dir=root))
    env=dict(os.environ,SPACE_TEMP=str(folder),SPACE_MODE=mode,LIGHTTTS_TRACE='1', LIGHTTTS_TEST_AUDIO=str(root/'zero.wav'), LIGHTTTS_TEST_MODEL='uninstalled')
    other=subprocess.Popen([str(root/'Spaces.app/Contents/MacOS/Receiver')], env=env,
                           stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    try:
        limit=time.monotonic()+20
        while not (folder/'ready-enter').exists():
            assert time.monotonic()<limit and other.poll() is None,'frontmost receiver missing'
            time.sleep(.05)
        out=subprocess.run([sys.argv[2],'-soundEffects','Off','-recordingWindow','Mini'],
            env=dict(env,RECEIVER=str(other.pid)),timeout=100,capture_output=True)
        stages=[]
        heights=[]
        print("LAB spaces.keys", [out.stderr.count(b"cancel " + k) for k in [b"register id=", b"dispatch id=1", b"dispatch id=2", b"dispatch id=3"]])
        print("LAB spaces.starts", out.stderr.count(b"LightTTS trace: recording-start-request "))
        print("LAB spaces.panels", out.stderr.count(b"LightTTS trace: panel-ordered-front "))
        for line in out.stdout.splitlines():
            if re.fullmatch(rb'LAB spaces\.[a-z]+ [0-9]+',line):
                print(line.decode())
                if b'.stage' in line: stages.append(int(line.split()[-1]))
                if b'.height' in line: heights.append(int(line.split()[-1]))
        if out.returncode!=0 or len(heights)!=10 or stages!=list(range(1,8)):
            return False
        assert other.wait(timeout=5)==0
        return True
    finally:
        if other.poll() is None:
            other.terminate()
            other.wait(timeout=5)

results = [trial(mode) for mode in ['function','common','direct']]
assert all(results), results
