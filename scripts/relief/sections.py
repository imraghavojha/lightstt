"""Ablations are diagnostic controls. No such version is built for distribution."""

import os, sys, subprocess, json, selectors, re
from pathlib import Path

assert os.environ["RUNNER_ENVIRONMENT"] == "github-hosted"
if len(sys.argv) > 1:
    app = Path(sys.argv[1]) / "Sources/LightTTS"

    def edit(path, tag, code):
        file = app / path
        s = file.read_text()
        assert s.count(tag) == 1, (tag, path)
        file.write_text(s.replace(tag, code))

    edit(
        "LightTTSApp.swift",
        "delegate?.catalogDidLoad()",
        """delegate?.catalogDidLoad()
            Task { @MainActor in await menu.study() }""",
    )
    p = app / "Views/MenuBar/MenuBarController.swift"
    p.write_text(p.read_text() + "\n" + Path("scripts/relief/Configuration.swift").read_text())
    edit(
        "AppController.swift",
        "func refreshLoginStatus() {",
        """func refreshLoginStatus() {
        guard Timing.variant != "login" else { return }
        let start=DispatchTime.now().uptimeNanoseconds
        defer { Timing.login += DispatchTime.now().uptimeNanoseconds-start }
        """,
    )
    base = "Views/Settings/"
    config = base + "Configuration/ConfigurationContent.swift"
    for tag, part in [
        ("appearanceCard", "appearance"),
        ("keyboardShortcutsCard", "keys"),
        ("PermissionsCard(controller: controller)", "permission"),
        ("applicationCard", "application"),
    ]:
        edit(
            config,
            "                " + tag + "\n",
            f'                if Timing.variant != "{part}" {{ {tag} }}\n',
        )
    edit(
        base + "Components/SettingsChoicePicker.swift",
        "ThemeArtwork(mode: index)",
        'if Timing.variant == "art" { Color.black } else { ThemeArtwork(mode: index) }',
    )
    edit(
        base + "PermissionsCard.swift",
        "private func refresh() {",
        """private func refresh() {
        guard Timing.variant != "tcc" else { return }
        let start=DispatchTime.now().uptimeNanoseconds
        defer { Timing.permissions += DispatchTime.now().uptimeNanoseconds-start }""",
    )
    for i, path in enumerate(
        [
            "SettingsView.swift",
            "Configuration/ConfigurationPageView.swift",
            "Components/ThemeArtwork.swift",
            "PermissionsCard.swift",
        ]
    ):
        tag = "var body: some View {"
        edit(base + path, tag, tag + f"\n        let _ = Timing.record({i})")
    sys.exit()
from resources import sample, report, rounded

cases = ["full", "login", "permission", "tcc", "art", "appearance", "keys", "application"]
for run, variant in enumerate(cases + cases[::-1] + cases[3:] + cases[:3]):
    with subprocess.Popen(
        [
            "./Run.app/Contents/MacOS/LightTTS",
            "--ui-fixture",
            "-soundEffects",
            "Off",
            "-recordingSound",
            "None",
            "-increaseMicVolume",
            "NO",
        ],
        env=dict(
            os.environ, STUDY=variant, LIGHTTTS_TEST_AUDIO="NOFILE", LIGHTTTS_TEST_MODEL="uninstalled"
        ),
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        bufsize=0,
    ) as p:
        try:
            with selectors.DefaultSelector() as sel:
                sel.register(p.stdout, selectors.EVENT_READ)
                for index in range(8):
                    while True:
                        assert sel.select(20), "timeout"
                        line = p.stdout.readline()
                        assert line, ("exit", run, index)
                        if re.fullmatch(rb"LAB page \[[0-9, ]+\]\n", line):
                            break
                    stats = json.loads(line.split(b" ", 2)[2])
                    assert stats[0] == (index if index < 7 else 99)
                    report("page." + variant, [run, stats, rounded(sample(p.pid))])
            assert p.wait(timeout=12) == 0
        finally:
            if p.poll() is None:
                p.kill()
