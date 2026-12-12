from pathlib import Path
import os, sys, subprocess, time, re, selectors, wave, json, shutil

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
if len(sys.argv) == 2:
    app = Path(sys.argv[1]) / "Sources/LightTTS"
    launch = app / "LightTTSApp.swift"
    s = launch.read_text()
    for n, key in enumerate(["main-entry", "appkit-ready", "status-item-created", "catalog-ready"]):
        code = 'LaunchTrace.mark("' + key + '")'
        file = app / "AppController.swift" if n == 3 else launch
        s = file.read_text()
        assert s.count(code) == 1
        file.write_text(s.replace(code, code + "; regions(" + str([0, 1, 3, 4][n]) + ")"))
    s = launch.read_text()
    assert (
        s.count("let controller = AppController();") == 1 and s.count("delegate?.catalogDidLoad()") == 1
    )
    launch.write_text(
        s.replace(
            "let controller = AppController();", "let controller = AppController(); regions(2);"
        ).replace(
            "delegate?.catalogDidLoad()",
            """delegate?.catalogDidLoad()
            Task { @MainActor in await menu.memoryTrial() }""",
        )
    )
    menu = app / "Views/MenuBar/MenuBarController.swift"
    menu.write_text(menu.read_text() + "\n" + Path("scripts/regions/Trial.swift").read_text())
    if os.environ.get("SLICE") == "sound":
        shutil.copy("scripts/regions/NativeSound.swift", app)
        shutil.copy("scripts/regions/DrawnSound.swift", app)
        s = menu.read_text()
        start = s.index("            let host = NSHostingView")
        end = s.index("            let screen", start)
        s = (
            s[:start]
            + """            let slice = ProcessInfo.processInfo.environment["REGION_MODE"]
            if slice == "drawn" {
                w.contentView=DrawnSound(app)
            } else if slice == "native" || slice == "empty" {
                w.contentView = slice=="native" ? NativeSound(app) : NSView(frame:NSRect(x:0,y:0,width:750,height:508))
            } else {
"""
            + s[start:end]
            + "            }\n"
            + s[end:]
        )
        a = s.index("        for (i, page)")
        b = s.index('        if how == "full" { precondition', a)
        s = (
            s[:a]
            + """        app.selectSettings("Sound")
        for i in 0...1 {
            openSettingsWindow()
            await pause(530)
            settle()
            precondition(app.settingsSelection == "Sound")
            if how == "native" { precondition(window!.contentView!.subviews.count > 16) }
            if how == "drawn" { precondition(window!.contentView!.subviews.count==14) }
            regions(Int32(14+2*i))
            window!.performClose(nil)
            await pause(625)
            precondition(window?.isVisible != true)
            regions(Int32(15+2*i))
        }
        window=nil
        settingsHost=nil
        await pause(550)
        regions(18)
"""
            + s[b:]
        )
        menu.write_text(s)
    sys.exit()
from resources import sample, delta, report, summary, rounded

with wave.open("silence.wav", "wb") as audio:
    audio.setparams((1, 2, 16000, 0, "NONE", "not compressed"))
    audio.writeframes(bytes(64000))
cases = [(program, mode) for mode in ("none", "status", "full") for program in ("speed", "size")]
if os.environ.get("SLICE") == "sound":
    cases = [
        ("speed", mode)
        for mode in ("swiftui", "drawn", "native", "empty", "drawn", "native", "empty", "swiftui")
    ]
else:
    report("regions.program", [Path(p).stat().st_size for p in ("speed", "size")])
for action, (program, mode) in enumerate(cases + cases[::-1]):
    report("regions.begin", [action, program, mode])
    with subprocess.Popen(
        [
            "./" + program,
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
        env=dict(
            os.environ,
            REGION_MODE=mode,
            LIGHTTTS_TEST_AUDIO=str(Path("silence.wav").resolve()),
            LIGHTTTS_TEST_MODEL="uninstalled",
        ),
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        bufsize=0,
    ) as p:
        try:
            with selectors.DefaultSelector() as selector:
                selector.register(p.stdout, selectors.EVENT_READ)
                for stage in range(19):
                    while True:
                        assert selector.select(20), "no evidence"
                        line = p.stdout.readline()
                        assert line, ("exit", p.poll(), stage)
                        if re.fullmatch(rb"LAB heap \[[0-9, ]+\]\n", line):
                            break
                    array = json.loads(line.split(b" ", 2)[2])
                    assert array[0] == stage and len(array) >= 37 and array[1] > 0 and array[11] > 0
                    report("regions.stage", [action, stage, rounded(sample(p.pid)), array[1:]])
            assert p.wait(timeout=10) == 0
        finally:
            if p.poll() is None:
                p.kill()
