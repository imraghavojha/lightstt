from pathlib import Path
import os, sys, selectors, subprocess, re, json, time

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted" and os.environ["GITHUB_ACTIONS"] == "true"
assert subprocess.check_output(["sysctl", "-n", "hw.model"]).startswith(b"VirtualMac")

if len(sys.argv) == 2:
    base = Path(sys.argv[1]) / "Sources/LightTTS"

    def edit(file, orig, repl):
        p = base / file
        s = p.read_text()
        assert s.count(orig) == 1, (file, orig)
        p.write_text(s.replace(orig, repl))

    file = "LightTTSApp.swift"
    edit(
        file,
        'LaunchTrace.mark("main-entry")',
        """func setup() -> (AppController,MenuBarController,AppDelegate) {
        LaunchTrace.mark("main-entry")""",
    )
    edit(
        file,
        "delegate?.catalogDidLoad()",
        """delegate?.catalogDidLoad()
            Task { @MainActor in await menu.study() }""",
    )
    edit(
        file,
        "withExtendedLifetime((controller, menu, delegate)) { app.run() }",
        """return (controller,menu,delegate)
        }
        let state=Boot.pool ? autoreleasepool(invoking:setup) : setup()
        withExtendedLifetime(state) { NSApp.run() }""",
    )
    menu = "Views/MenuBar/MenuBarController.swift"
    edit(
        menu,
        "private let menu = NSMenu()",
        """private lazy var menu:NSMenu = {
        let value = NSMenu()
        value.delegate = self
        value.autoenablesItems = false
        return value
    }()""",
    )
    edit(
        menu,
        "menu.delegate = self\n        menu.autoenablesItems = false",
        "if !Boot.later { _ = menu }",
    )
    p = base / menu
    p.write_text(p.read_text() + "\n" + Path("scripts/startup/Study.swift").read_text())
    edit("AppController.swift", "private let audioDucking =", "private lazy var audioDucking =")
    edit(
        "AppController.swift",
        "super.init()",
        "super.init()\n        if !Boot.later { _ = audioDucking }",
    )
    edit(
        "AppController.swift",
        "await AVCaptureDevice.requestAccess(for: .audio)",
        "AVCaptureDevice.authorizationStatus(for:.audio) == .authorized",
    )
    edit(
        "Views/Popup/PopupPresenter.swift",
        "hud?.didHide()",
        """hud?.didHide()
            if Boot.release {
                NSWorkspace.shared.notificationCenter.removeObserver(self)
                NotificationCenter.default.removeObserver(self)
                panel = nil
                hud = nil
            }""",
    )
    sys.exit()

from resources import rounded, report, sample

cases = ["stock", "defer", "both", "release", "pool"]
sequence = (
    cases + cases[::-1] + cases[2:] + cases[:2] + cases[::-1] + cases[1:] + cases[:1] + cases[::-1]
)
for i, name in enumerate(sequence):
    t = time.monotonic()
    with subprocess.Popen(
        [
            "./Run.app/Contents/MacOS/LightTTS",
            "-soundEffects",
            "Off",
            "-recordingSound",
            "None",
            "-increaseMicVolume",
            "NO",
            "-recordingWindow",
            "Mini",
        ],
        env=dict(os.environ, LIGHTTTS_BOOT=name, LIGHTTTS_TEST_MODEL="uninstalled"),
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        bufsize=0,
    ) as p:
        try:
            with selectors.DefaultSelector() as s:
                s.register(p.stdout, selectors.EVENT_READ)
                for n in range(14):
                    while True:
                        assert s.select(12), ("timeout", i, name, n)
                        line = p.stdout.readline()
                        assert line, ("exit", i, name, n)
                        if re.fullmatch(rb"LAB boot \[[0-9, ]+\]\n", line):
                            break
                    now = time.monotonic()
                    row = json.loads(line.split(b" ", 2)[2])
                    assert len(row) == 3 and row[0] == n
                    report(
                        "boot." + name,
                        [i, n, round((now - t) * 1e3, 3), row[1:], rounded(sample(p.pid))],
                    )
            assert p.wait(timeout=12) == 0
        finally:
            if p.poll() is None:
                p.kill()
report("boot.total", [len(sequence), len(sequence) * 6])
