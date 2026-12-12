"""Profile aggregate memory after repeated Core Audio opens on a silent Apple VM."""

from pathlib import Path
import os, re, select, subprocess, sys


tmp = Path(sys.argv[1])
assert __debug__
if sys.argv[2:] == ["patch"]:
    base = tmp / "source/Sources/LightTTS"
    assert base.resolve() != Path(__file__).resolve().parents[2] / "Sources/LightTTS"

    def replace(file, old, new):
        p = base / file
        t = p.read_text()
        assert t.count(old) == 1, (file, old)
        p.write_text(t.replace(old, new))

    replace(
        "AppController.swift",
        "await AVCaptureDevice.requestAccess(for: .audio)",
        "AVCaptureDevice.authorizationStatus(for: .audio) == .authorized",
    )
    tag = "delegate?.catalogDidLoad()"
    replace(
        "LightTTSApp.swift",
        tag,
        tag
        + """
            if let controller {
                Task { @MainActor in await HALGrowth.run(controller,menu) }
            }""",
    )
    with (base / "Views/MenuBar/MenuBarController.swift").open("a") as f:
        f.write("""
extension MenuBarController {
    func endProbe() {
        menuNeedsUpdate(menu)
        let index = menu.indexOfItem(withTitle: "Quit LightTTS")
        precondition(index >= 0)
        menu.performActionForItem(at:index)
    }
}
""")
    tag = "    var recordingPanelVisible: Bool"
    replace(
        "AppController.swift",
        tag,
        """    var routeObserved: UInt32? { input.route?.device }
    var inputObserved: InputHealth.Signal? { input.signal }
"""
        + tag,
    )
    tag = "        try unit.start()"
    replace(
        "AudioCapture.swift", tag, tag + "\n        RouteCensus.shared.opened(unit,expected.device)"
    )
    tag = "        let result = samples.take()"
    replace(
        "AudioCapture.swift",
        tag,
        tag + "\n        RouteCensus.shared.ended(result,failed:interrupted)",
    )
    tag = "    private let source: Source"
    replace(
        "Platform/macOS/Capture/HALInput.swift",
        tag,
        tag
        + """
    var directClient: Bool { if case .device = source { return true }; return false }
""",
    )
    sys.exit()

assert len(sys.argv) == 2
assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
from resources import report, rounded, sample
from page_objects import scan

assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")
expected = [[phase, i] for phase in range(4) for i in range(0, 1001, 100)]
samples = []
seen = []
env = dict(os.environ, VIRTUAL_RUNNER="yes", LIGHTTTS_TEST_MODEL="uninstalled")
app = tmp / "exercise.app/Contents/MacOS/LightTTS"
child = subprocess.Popen(
    [app, "--ui-fixture", "-increaseMicVolume", "NO"],
    env=env,
    stdout=subprocess.PIPE,
    stderr=subprocess.DEVNULL,
    bufsize=0,
)
try:
    while True:
        assert select.select([child.stdout], [], [], 90)[0], "timeout"
        line = child.stdout.readline()
        if not line:
            break
        if re.fullmatch(rb"PHASEFAULT [0-9]+\n", line):
            report("hal.fault", int(line.split()[1]))
            raise AssertionError("missing capture postcondition")
        if re.fullmatch(rb"CENSUS(?: [0-9]+){5}\n", line):
            counts = list(map(int, line.split()[1:]))
            seen.append(counts)
        if re.fullmatch(rb"PHASE [0-9]+ [0-9]+ [0-9]+\n", line):
            p, n, count = map(int, line.split()[1:])
            assert [p, n] == expected[len(samples)] and len(seen) == len(samples) + 1
            assert count == counts[2] == (n + (p - 1) * 1000 if p else 0)
        if re.fullmatch(rb"HEAP [0-9]+ [0-9]+ [0-9]+\n", line):
            heap = list(map(int, line.split()[1:]))
            samples.append([p, n])
            report("hal.census", [p, n, *counts, *heap, *rounded(sample(child.pid))])
            assert (
                subprocess.run(["pgrep", "-P", str(child.pid)], capture_output=True).returncode == 1
            )
            if n in (0, 500, 1000):
                scan(child.pid, [p, n])
                Path("sampled").touch()
    code = child.wait(timeout=20)
    report("hal.quit", [len(samples), code])
    assert code == 0 and samples == expected
    assert seen[-1][:4] == [2000, 1000, 3000, 0] and seen[-1][-1] > 0
finally:
    if child.poll() is None:
        child.kill()
        child.wait()
