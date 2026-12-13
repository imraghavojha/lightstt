import sys, os, subprocess, re, json, selectors, time, shutil
from pathlib import Path

assert __debug__
signals = os.getenv("PICKER_SIGNALS") == "1"
if len(sys.argv) == 2:
    root = Path(sys.argv[1]) / "Sources/LightTTS"

    assert root.resolve() != Path("Sources/LightTTS").resolve()

    def inject(path, old, new, append=""):
        f = root / path
        t = f.read_text()
        assert t.count(old) == 1
        f.write_text(t.replace(old, new) + append)

    shutil.copy("scripts/picker/Controller.swift", root / "PickerExercise.swift")
    inject(
        "LightTTSApp.swift",
        "delegate?.catalogDidLoad()",
        """delegate?.catalogDidLoad()
            if let controller { Task { @MainActor in await PickerExercise.run(controller, menu:menu) } }""",
    )
    inject(
        "AppController.swift",
        "await AVCaptureDevice.requestAccess(for: .audio)",
        "AVCaptureDevice.authorizationStatus(for: .audio) == .authorized",
        """
extension AppController {
    var activeDevice:UInt32? {input.route?.device}
    var activeSignal:InputHealth.Signal? {input.signal}
}
""",
    )
    inject(
        "Views/MenuBar/MenuBarController.swift",
        "    private func microphoneItem()",
        "    private func microphoneItem()",
        """
extension MenuBarController {
    func pickerItems() -> NSMenu {
        menuNeedsUpdate(menu)
        let options = menu.items.filter { $0.title.components(separatedBy:"\\t").first == "Microphone" }
        guard options.count == 1, let result = options[0].submenu else {
            PickerExercise.emit(9, 999, options.count)
            exit(4)
        }
        return result
    }
}
""",
    )
    if signals:
        sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
        from virtual.instrument import observe_signal

        observe_signal(inject)
        shutil.copy("Tests/VirtualInput/Signature.swift", root)
        witness = Path("Tests/VirtualInput/Exercise.swift").read_text()
        boundary = "@MainActor enum SignalExercise"
        assert witness.count(boundary) == 1
        (root / "SignalWitness.swift").write_text(witness.split(boundary)[0])
    sys.exit()
assert os.environ.get("RUNNER_ENVIRONMENT") == "github-hosted"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")


tracking = []
signatures = []


def read(p, stage):
    deadline = time.monotonic() + 20
    with selectors.DefaultSelector() as sel:
        sel.register(p.stdout, selectors.EVENT_READ)
        while sel.select(max(0, deadline - time.monotonic())):
            line = p.stdout.readline()
            assert line, ("closed", stage, p.poll())
            if re.fullmatch(rb"LAB picker\.[a-z]+ \[[0-9, -]+\]\n", line):
                print(line.decode(), end="", flush=True)
                if line.startswith(b"LAB picker.samples "):
                    row = json.loads(line.split(b" ", 2)[-1])
                    assert len(row) == 10 and row[8:] == [1, 0]
                    signatures.append(row[0])
                if line.startswith(b"LAB picker.mark "):
                    event = json.loads(line.split(b" ", 2)[-1])[0]
                    if event < 2:
                        tracking.append(event)
                if line.startswith(b"LAB picker." + stage + b" ") and not line.startswith(
                    b"LAB picker.prompt [0,"
                ):
                    return json.loads(line.split(b" ", 2)[-1])
    raise RuntimeError("no evidence")


env = dict(os.environ, VIRTUAL_RUNNER="yes", LIGHTTTS_TEST_MODEL="uninstalled")


def launch(cmd):
    return subprocess.Popen(
        cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0, env=env
    )


with (
    launch(
        [
            sys.argv[1],
            "--ui-fixture",
            "-soundEffects",
            "Off",
            "-recordingSound",
            "None",
            "-increaseMicVolume",
            "NO",
            "-recordingWindow",
            "Mini",
        ]
    ) as app,
    launch([sys.argv[2], str(app.pid)]) as driver,
):
    try:
        ok = 0
        for _ in range(37):
            phase, index, previous = read(app, b"prompt")
            assert phase != 9
            if phase == 4:
                assert ok == 36 and index == 12
                break
            assert phase == ok % 3 + 1
            driver.stdin.write(bytes([48 + phase, 48 + index, 48 + previous]))
            try:
                evidence = read(driver, b"result")
            except BaseException:
                app.kill()
                for row in app.stdout:
                    if re.fullmatch(rb"LAB picker\.[a-z]+ \[[0-9, -]+\]\n", row):
                        print(row.decode().strip())
                raise
            assert evidence == [phase, index]
            app.stdin.write(b"A")
            ok += 1
        assert tracking == [0, 1] * 12, "missing or duplicate native menu tracking"
        if signals:
            assert signatures == [0, 4, 1, 3, 2, 1, 4, 0, 3, 0, 2, 4]
        else:
            assert not signatures
        driver.stdin.write(b"Q")
        assert driver.wait(timeout=6) == 0 and app.wait(timeout=8) == 0 and ok == 36
    finally:
        for client in [app, driver]:
            if client.poll() is None:
                client.kill()
