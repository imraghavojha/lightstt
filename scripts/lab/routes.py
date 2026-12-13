import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

assert __debug__
if len(sys.argv) == 2:
    app = Path(sys.argv[1]) / "Sources/LightTTS"
    assert app.resolve() != Path(__file__).resolve().parents[2] / "Sources/LightTTS"
    shutil.copy("Tests/Hosted/RouteExercise.swift", app)

    def edit(file, old, new, plus=""):
        path = app / file
        code = path.read_text()
        assert code.count(old) == 1
        path.write_text(code.replace(old, new) + plus)

    edit(
        "LightTTSApp.swift",
        "delegate?.catalogDidLoad()",
        """delegate?.catalogDidLoad()
            if let controller { Task { @MainActor in await RouteExercise.run(controller, menu: menu) } }""",
    )
    edit(
        "AppController.swift",
        "await AVCaptureDevice.requestAccess(for: .audio)",
        "AVCaptureDevice.authorizationStatus(for: .audio) == .authorized",
        """
extension AppController {
    var observedDevice: UInt32? { input.route?.device }
    var observedSignal: InputHealth.Signal? { input.signal }
}
""",
    )
    edit(
        "Views/MenuBar/MenuBarController.swift",
        "    private func microphoneItem() -> NSMenuItem {",
        """    func realMicrophones() -> NSMenu { microphoneItem().submenu! }
    private func microphoneItem() -> NSMenuItem {""",
    )
    edit(
        "AudioCapture.swift",
        "    private var broken = false",
        "    private var broken = false\n    private let routeNumber = FrameCount.shared.begin()",
    )
    edit(
        "AudioCapture.swift",
        "        try unit.start()",
        "        try unit.start()\n        FrameCount.shared.opened(routeNumber, unit: unit)",
    )
    edit(
        "AudioCapture.swift",
        "        let result = samples",
        "        FrameCount.shared.record(routeNumber, samples.count)\n        let result = samples",
    )
    edit(
        "Platform/macOS/Capture/RouteMonitor.swift",
        "if let observation = LTHALObservation(",
        "if !FrameCount.shared.reject, let observation = LTHALObservation(",
        "\nextension RouteMonitor { var confirmedCount: Int { installed.count } }\n",
    )
    edit(
        "InputDevices.swift",
        "guard let device = active, device == expected.device else",
        "guard !FrameCount.shared.changed, let device = active, device == expected.device else",
    )
    sys.exit()
assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"


def prop(name):
    return subprocess.run(["sysctl", "-n", name], capture_output=True).stdout.strip()


virtual = prop("hw.model").startswith(b"VirtualMac") or prop("kern.hv_vmm_present") == b"1"
assert virtual
env = dict(os.environ, VIRTUAL_RUNNER="yes" if virtual else "no", LIGHTTTS_TEST_MODEL="uninstalled")
r = subprocess.run(
    [
        sys.argv[2],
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
    capture_output=True,
    env=env,
    timeout=240,
)
retired = []
watch = []
unplug = total = None
for line in r.stdout.splitlines():
    if re.fullmatch(rb"LAB route\.[a-z]+ \[[0-9, ]+\]", line):
        print(line.decode())
        if b".retired" in line:
            retired.append(json.loads(line.split(b" ", 2)[2]))
        if b".watch" in line:
            watch.append(json.loads(line.split(b" ", 2)[2])[0])
        if b".unplug" in line:
            unplug = json.loads(line.split(b" ", 2)[2])
        if b".total" in line:
            total = json.loads(line.split(b" ", 2)[2])
assert r.returncode == 0 and total == [144, 0] and unplug == [6], ("route exercise", r.returncode)
assert watch == list(range(7)), ("missing readback failures", watch)
assert retired == [[200, 0]], "retained subscriptions"
