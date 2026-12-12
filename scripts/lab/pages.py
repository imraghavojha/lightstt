import os, re, subprocess, sys
from pathlib import Path

tmp = Path(sys.argv[1])
path = tmp / "source/Sources/LightTTS"
if len(sys.argv) == 3:

    def replace(name, a, b):
        f = path / name
        data = f.read_text()
        assert data.count(a) == 1
        f.write_text(data.replace(a, b))

    replace(
        "LightTTSApp.swift",
        "delegate?.catalogDidLoad()",
        """delegate?.catalogDidLoad()
            if let controller {
                Task { @MainActor in await PageRetention.run(controller,menu) }
            }""",
    )
    p = "Views/MenuBar/MenuBarController.swift"
    replace(p, "AnyView(SettingsView(controller: app).ignoresSafeArea())", "PageRetention.content(app)")
    with (path / p).open("a") as f:
        f.write("""
extension MenuBarController {
    var probeWindow: NSWindow { window! }
    func releaseProbe() {
        window?.delegate = nil
        window?.contentView = nil
        window = nil
        settingsHost = nil
    }
    func endProbe() {
        menuNeedsUpdate(menu)
        let index = menu.indexOfItem(withTitle: "Quit LightTTS")
        precondition(index >= 0)
        menu.performActionForItem(at:index)
    }
}
""")
    (path / "PageRetention.swift").write_bytes(Path("scripts/lab/pages.swift").read_bytes())
else:
    from resources import report, rounded, sample
    from page_objects import scan

    app = tmp / "exercise.app/Contents/MacOS/LightTTS"
    child = subprocess.Popen(
        [str(app)],
        env=dict(os.environ, LIGHTTTS_TEST_AUDIO="no.wav"),
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        bufsize=0,
    )
    seq = []
    import time, select

    stop = None
    while True:
        if stop is not None:
            assert time.monotonic() < stop, "quit timeout"
        assert select.select([child.stdout], [], [], 100 if stop is None else 28)[0], "stage timeout"
        line = child.stdout.readline()
        if not line:
            break
        if re.fullmatch(rb"PAGEFAULT [0-9]+\n", line):
            report("pages.fault", int(line.split()[1]))
            raise RuntimeError("sidebar selection, window or visibility failure")
        if re.fullmatch(rb"PAGES [0-9]+ [0-9]+ [0-9]+ [0-9]+\n", line):
            info = list(map(int, line.split()[1:]))
        if re.fullmatch(rb"TIMES(?: [0-9]+)+\n", line):
            report("pages.times", list(map(int, line.split()[1:])))
        if re.fullmatch(rb"HEAP [0-9]+ [0-9]+ [0-9]+\n", line):
            heap = list(map(int, line.split()[1:]))
            report("pages.snapshot", info + heap + rounded(sample(child.pid)))
            seq.append(info[:2])
            assert info[2] == info[1] * 4
            if info[1] in (5, 25, 30):
                scan(child.pid, info[:2])
                Path("sampled").touch()
            if len(seq) == 48:
                stop = time.monotonic() + 30
    assert child.wait(timeout=30) == 0
    assert seq == [
        [mode, i]
        for mode in ([0, 1, 2, 3, 3, 2, 1, 0] if os.getenv("PAGE_MODES") else [0, 1, 2, 3, 4, 5, 1, 0])
        for i in range(5, 31, 5)
    ]
