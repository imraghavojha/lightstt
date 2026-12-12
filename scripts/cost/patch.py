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
        fputs("CPU \\(stage) \\(user) \\(kernel)\n", stderr)
""".replace("\\\\(", "\\("),
        )
    )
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
(folder / "profile.py").write_text(loop + Path("scripts/cost/plan.py").read_text())
