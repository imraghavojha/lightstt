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
    p = base / menu
    p.write_text(p.read_text() + "\n" + Path("scripts/startup/Study.swift").read_text())
    edit(
        "AppController.swift",
        "await AVCaptureDevice.requestAccess(for: .audio)",
        "AVCaptureDevice.authorizationStatus(for:.audio) == .authorized",
    )
    sys.exit()

from resources import rounded, report, sample

cases = ["pool", "nano", "space", "magazine", "nano_space", "aggressive"]
options = {
    "pool": {},
    "nano": {"MallocNanoZone": "0"},
    "space": {"MallocSpaceEfficient": "1"},
    "magazine": {"MallocMaxMagazines": "1"},
    "nano_space": {"MallocNanoZone": "0", "MallocSpaceEfficient": "1"},
    "aggressive": {"MallocAggressiveMadvise": "1"},
}
order = [cases[i:] + cases[:i] for i in range(len(cases))]
sequence = sum(order + [block[::-1] for block in order], [])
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
        env=dict(
            os.environ,
            LIGHTTTS_BOOT=name,
            LIGHTTTS_TEST_MODEL="uninstalled",
            **options[name],
        ),
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        bufsize=0,
    ) as p:
        try:
            with selectors.DefaultSelector() as s:
                s.register(p.stdout, selectors.EVENT_READ)
                for n in range(16):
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
