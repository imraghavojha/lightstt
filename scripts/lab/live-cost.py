"""Run the same AppController path against only silent hosted VM inputs."""
import os
from pathlib import Path
import re
import selectors
import shutil
import subprocess
import sys
import time

assert os.environ['RUNNER_ENVIRONMENT'] == 'github-hosted'
if len(sys.argv) == 2:
    app = Path(sys.argv[1]) / 'Sources/LightTTS'
    shutil.copy('Tests/Hosted/InputCost.swift', app)

    def replace(file, before, after):
        path = app / file
        code = path.read_text()
        assert code.count(before) == 1
        path.write_text(code.replace(before, after))

    replace('LightTTSApp.swift', 'delegate?.catalogDidLoad()', '''delegate?.catalogDidLoad()
            if let controller { Task { @MainActor in await InputCost.run(controller) } }''')
    replace('AppController.swift', 'await AVCaptureDevice.requestAccess(for: .audio)',
            'AVCaptureDevice.authorizationStatus(for: .audio) == .authorized')
    replace('AudioCapture.swift', 'let result = samples',
            'InputCost.event(5, samples.count); let result = samples')
    if (app / 'Platform/macOS/Capture/HALInput.swift').exists():
        replace('AudioCapture.swift', 'try unit.start()',
                'try unit.start(); InputCost.checkDevice(unit.device)')
    else:
        replace('AudioCapture.swift', 'try engine.start()',
                'try engine.start(); InputCost.verify(engine.inputNode.audioUnit)')
    replace("Platform/macOS/Capture/HALInput.swift","    var healthy: Bool {", """    var testDirect: Bool { if case .device = source { return true };return false }
    var healthy: Bool {""")
    replace('AudioCapture.swift','InputCost.checkDevice(unit.device)', 'precondition(unit.testDirect); InputCost.checkDevice(unit.device)')
    sys.exit()

from resources import sample, delta, rounded, report

def prop(name):
    return subprocess.run(['sysctl', '-n', name], capture_output=True).stdout.strip()

assert prop('hw.model').startswith(b'VirtualMac') or prop('kern.hv_vmm_present') == b'1'
env = dict(os.environ, VIRTUAL_RUNNER='yes', LIGHTTTS_TEST_MODEL='uninstalled')
for i, name in enumerate(['block', 'candidate', 'candidate', 'block'] * 2):
    env['PIN_INPUT'] = 'yes' if i < 4 else 'no'
    p = subprocess.Popen(['./' + name, '--ui-fixture', '-soundEffects', 'Off', '-recordingSound', 'None',
                          '-increaseMicVolume', 'NO', '-recordingWindow', 'Mini'],
                         stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0, env=env)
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
                    if re.fullmatch(rb'LAB live [1-7] [0-9]+\n', line):
                        break
                stage, frames = map(int, line.split()[2:4])
                assert stage == n, ('unexpected state', name, n, stage)
                marks[n], counters[n] = time.monotonic(), sample(p.pid)
                if n in (1, 3, 4):
                    assert subprocess.run(['pgrep', '-P', str(p.pid)], capture_output=True).returncode == 1
                if n == 2:
                    aggregate = frames
                    assert not aggregate or (i >= 4 and name == 'block')
                if n == 3:
                    time.sleep(max(0, marks[n] + 60 - time.monotonic()))
                    p.stdin.write(bytes([84]))
                if n == 5:
                    received = frames
        assert p.wait(timeout=8) == 0
        elapsed = marks[4] - marks[3]
        report('live.interval', [i, round(elapsed, 4), received])
        assert 59.95 <= elapsed <= 61, (elapsed, received)
        assert abs(received / 16000 - elapsed) < .35, ('missing frames', name, received)
        report('live.' + name, dict(run=i, pin=i < 4, aggregate=aggregate, frames=received, seconds=round(elapsed, 3),
            initial=rounded(counters[1]), opening=delta(counters[1], counters[3]),
            opening_ms=round(1000*(marks[3]-marks[1]), 3),
            active=delta(counters[3], counters[4], 60 / elapsed),
            stopping=delta(counters[4], counters[6]), stopped=delta(counters[6], counters[7]),
            whole=delta(counters[1], counters[7])))
    finally:
        if p.poll() is None:
            p.kill()
            p.wait()
