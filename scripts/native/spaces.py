from pathlib import Path
import os
import re
import shutil
import subprocess
import sys
import time
import wave
root=Path(sys.argv[1])
assert os.environ['RUNNER_ENVIRONMENT']=='github-hosted'
if len(sys.argv)==2:
    app=root/'Sources/LightTTS'
    shutil.copy('Tests/Hosted/SpaceExercise.swift',app)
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
        return installHotkey()
    }
    var visibleInActiveSpace: Bool { popup.surfaceVisible }
}
''')
    edit("Views/Popup/PopupPresenter.swift",'    var transparent: Bool {','''    var surfaceVisible: Bool {
        guard visible, let panel else { return false }
        return panel.isOnActiveSpace && panel.occlusionState.contains(.visible)
    }
    var transparent: Bool {''')
    sys.exit()
with wave.open(str(root/'zero.wav'),'wb') as out:
    out.setparams((1,2,16000,0,'NONE',''))
    out.writeframes(bytes(16000*2*60))
env=dict(os.environ,SPACE_TEMP=str(root), LIGHTTTS_TEST_AUDIO=str(root/'zero.wav'), LIGHTTTS_TEST_MODEL='uninstalled')
other=subprocess.Popen([str(root/'Spaces.app/Contents/MacOS/Receiver')], env=env,
                       stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
try:
    limit=time.monotonic()+20
    while not (root/'ready-enter').exists():
        assert time.monotonic()<limit and other.poll() is None,'frontmost receiver missing'
        time.sleep(.05)
    out=subprocess.run([sys.argv[2],'-soundEffects','Off','-recordingWindow','Mini'],
        env=dict(env,RECEIVER=str(other.pid)),timeout=100,capture_output=True)
    stages=[]
    for line in out.stdout.splitlines():
        if re.fullmatch(rb'LAB spaces\.[a-z]+ [0-9]+',line):
            print(line.decode())
            if b'.stage' in line: stages.append(int(line.split()[-1]))
    assert out.returncode==0 and stages==list(range(1,8)), ('spaces check',out.returncode)
    assert other.wait(timeout=5)==0
finally:
    if other.poll() is None:
        other.terminate()
        other.wait(timeout=5)
