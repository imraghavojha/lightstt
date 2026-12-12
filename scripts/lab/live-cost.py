import json

"""Run the same AppController path against only silent hosted VM inputs."""
import os
from pathlib import Path
import re
import selectors
import shutil
import subprocess
import sys
import time

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
if len(sys.argv) == 2:
    app = Path(sys.argv[1]) / "Sources/LightTTS"
    shutil.copy("Tests/Hosted/InputCost.swift", app)

    def replace(file, before, after):
        path = app / file
        code = path.read_text()
        assert code.count(before) == 1
        path.write_text(code.replace(before, after))

    replace(
        "LightTTSApp.swift",
        "delegate?.catalogDidLoad()",
        """delegate?.catalogDidLoad()
            if let controller { Task { @MainActor in await InputCost.run(controller) } }""",
    )
    replace(
        "AppController.swift",
        "await AVCaptureDevice.requestAccess(for: .audio)",
        "AVCaptureDevice.authorizationStatus(for: .audio) == .authorized",
    )
    replace(
        "AudioCapture.swift",
        "let result = samples",
        "InputCost.event(5, samples.count); let result = samples",
    )
    if (app / "Platform/macOS/Capture/HALInput.swift").exists():
        replace(
            "AudioCapture.swift",
            "try unit.start()",
            "try unit.start(); InputCost.checkDevice(unit.device)",
        )
    else:
        replace(
            "AudioCapture.swift",
            "try engine.start()",
            "try engine.start(); InputCost.verify(engine.inputNode.audioUnit)",
        )
    shutil.copy("Tests/VirtualInput/Signature.swift", app)
    if (app / "Platform/macOS/Capture/HALInput.swift").exists():
        hal = "Platform/macOS/Capture/HALInput.swift"
        replace(
            hal,
            "    private(set) var clock =",
            "    var testFrames=0;var testCalls=0\n    private(set) var clock =",
        )
        replace(
            hal,
            "            let stamp = time.pointee",
            "            testFrames += Int(frames);testCalls += 1;let stamp = time.pointee",
        )
        replace(
            hal,
            "    func seal() -> Bool",
            """    func count(_ data:UnsafeBufferPointer<Float>) {
            InputCost.check(data,raw:render.testFrames,calls:render.testCalls,errors:0)
        }
    func seal() -> Bool""",
        )
        replace(
            hal,
            "        let status = render.packets.close()",
            "        let status = render.packets.close();precondition(status != .timedOut)",
        )
        replace(
            "AudioCapture.swift",
            "InputCost.checkDevice(unit.device)",
            "InputCost.checkDevice(unit.device);InputCost.format(unit.format)",
        )
        replace(
            "AudioCapture.swift",
            "let result = samples.take()",
            "let result = samples.take();if let source {result.withSamples(source.count)}",
        )
    else:
        replace(
            "AudioCapture.swift",
            "        node.installTap",
            "        InputCost.format(format)\n        node.installTap",
        )
        replace(
            "AudioCapture.swift",
            "    private func append(",
            """    private var testFrames=0, testCalls=0, failures=0
    private func append(""",
        )
        replace(
            "AudioCapture.swift",
            "            var supplied = false",
            "            self.lock.lock(); self.testFrames += Int(buffer.frameLength);self.testCalls+=1; self.lock.unlock()\n            var supplied = false",
        )
        replace(
            "AudioCapture.swift",
            "            guard error == nil",
            "            if error != nil {self.lock.lock();self.failures+=1;self.lock.unlock()}\n            guard error == nil",
        )
        replace(
            "AudioCapture.swift",
            "let result = samples; lock.unlock()",
            """let result = samples; let raw=testFrames,calls=testCalls,errors=failures;lock.unlock()
        result.withUnsafeBufferPointer{InputCost.check($0,raw:raw,calls:calls,errors:errors)}""",
        )
    sys.exit()

from resources import sample, delta, rounded, report


def prop(name):
    return subprocess.run(["sysctl", "-n", name], capture_output=True).stdout.strip()


assert prop("hw.model").startswith(b"VirtualMac") or prop("kern.hv_vmm_present") == b"1"
env = dict(os.environ, VIRTUAL_RUNNER="yes", LIGHTTTS_TEST_MODEL="uninstalled")
plan = [
    (index, name)
    for repeat in range(2)
    for index in [0, 1, 2, 3, 4]
    for name in (["main", "candidate"] if repeat == 0 else ["candidate", "main"])
]
faults = []
for i, (index, name) in enumerate(plan):
    env["PIN_INPUT"] = "yes"
    env["PIN_SIGNAL"] = str(index)
    extra = []
    p = subprocess.Popen(
        [
            "./" + name,
            "--ui-fixture",
            "-soundEffects",
            "Off",
            "-recordingSound",
            "None",
            "-increaseMicVolume",
            "NO",
            "-recordingWindow",
            "Mini",
        ],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        bufsize=0,
        env=env,
    )
    marks = {}
    try:
        with selectors.DefaultSelector() as selector:
            selector.register(p.stdout, selectors.EVENT_READ)
            for n in range(1, 8):
                deadline = time.monotonic() + 18
                while True:
                    assert selector.select(max(0, deadline - time.monotonic()))
                    line = p.stdout.readline()
                    assert line
                    if re.fullmatch(rb"LAB (format|integrity) \[[-0-9, ]+\]\n", line):
                        extra.append(json.loads(line.split(b" ", 2)[2]))
                    if re.fullmatch(rb"LAB live [1-7] [0-9]+\n", line):
                        break
                stage, frames = map(int, line.split()[2:])
                assert stage == n
                marks[n] = time.monotonic()
                if n == 2:
                    assert frames == 0
                if n == 3:
                    time.sleep(4)
                    p.stdin.write(b"T")
                if n == 5:
                    received = frames
        assert p.wait(timeout=8) == 0 and abs(received / 16000 - (marks[4] - marks[3])) < 0.35
        assert (
            len(extra) == 2
            and extra[0] == [[16000, 1], [48000, 2], [8000, 1], [44100, 2], [32000, 1]][index]
        )
        proof = extra[1]
        assert (
            proof[0] == index
            and proof[3] == received
            and proof[8] == 1
            and proof[9] > 0
            and proof[10] == 0
        )
    except (AssertionError, BrokenPipeError, subprocess.TimeoutExpired):
        faults.append(i)
    finally:
        report("pins." + name, [i, index, len(marks), p.poll(), extra, int(i not in faults)])
        if p.poll() is None:
            p.kill()
            p.wait()
assert not faults, faults
