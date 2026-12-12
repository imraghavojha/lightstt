"""Graft process CPU snapshots into the two disposable release builds only."""

import os, sys
from pathlib import Path

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
root = Path(sys.argv[1])
if len(sys.argv) > 2:
    launcher = root / "Sources/LightTTS/LightTTSApp.swift"
    s = launcher.read_text()
    key = "static func mark(_ stage: String) {"
    assert s.count(key) == 1
    launcher.write_text(
        s.replace(
            key,
            key
            + r"""
        var u = rusage()
        precondition(getrusage(RUSAGE_SELF, &u) == 0)
        let user = Int64(u.ru_utime.tv_sec)*1000000 + Int64(u.ru_utime.tv_usec)
        let kernel = Int64(u.ru_stime.tv_sec)*1000000 + Int64(u.ru_stime.tv_usec)
        fputs("CPU \\(stage) \\(mach_absolute_time()) \\(user) \\(kernel)\n", stderr)
""".replace("\\\\(", "\\("),
        )
    )
    app = launcher.parent

    def block(path, key, name):
        p = app / path
        src = p.read_text()
        assert src.count(key) == 1, (key, src.count(key))
        p.write_text(
            src.replace(
                key,
                'LaunchTrace.mark("'
                + name
                + '-begin")\n defer { LaunchTrace.mark("'
                + name
                + '-end") }\n '
                + key,
            )
        )

    if (app / "HistoryArchive.swift").exists():
        block("HistoryArchive.swift", "prepare?()", "save")
        block("Platform/macOS/Insertion/ClipboardSession.swift", "let items = snapshot.map", "restore")
        block("Views/Popup/PopupPresenter.swift", "panel?.orderOut(nil)", "popup")
        block("FocusTarget.swift", "guard let element, ticket.current, frontmostPID()", "readback")
    else:
        block("AppController.swift", "hook?()", "save")
        block("FocusTarget.swift", "Self.pasteLock.lock(); defer { Self.pasteLock.unlock() }", "restore")
    sys.exit()

releases = root / "scripts/lab/releases.sh"
shell = releases.read_text()
tag = '    python3 scripts/lab/observe.py "$src"'
assert shell.count(tag) == 1
shell = shell.replace(tag, tag + '\n    python3 scripts/cost/patch.py "$src" instrument')
shell = (
    shell[: shell.index('python3 -u "$root/scripts/lab/releases.py"')]
    + """python3 -u "$root/scripts/lab/profile.py" "${names[@]}"\n"""
)
releases.write_text(shell)

folder = releases.parent
loop = (folder / "releases.py").read_text()
loop = loop[: loop.index("def experiment():")]
key = "self.visible_start = (first_display, self.sample())"
assert loop.count(key) == 1
loop = loop.replace(
    key,
    key
    + """
                    self.display_tick=rendered
                    self.costs=[]
                    self.external=threading.Thread(target=use_windows,args=(self,self.visible_start[1]))
                    self.external.start()""",
)
(folder / "profile.py").write_text(loop + Path("scripts/cost/plan.py").read_text())
