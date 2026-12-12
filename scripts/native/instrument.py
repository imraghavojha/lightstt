"""Ablate retained native UI resources without shipping the test hook."""
from pathlib import Path
import os

assert os.getenv('RUNNER_ENVIRONMENT') == 'github-hosted'
root = Path('Sources/LightTTS')


def patch(relative, old, new):
    path = root/relative
    code = path.read_text()
    assert code.count(old) == 1, old
    path.write_text(code.replace(old, new))


menu = 'Views/MenuBar/MenuBarController.swift'
patch(menu, 'AnyView(SettingsView(controller: app).ignoresSafeArea())', '''
        {
            let study = ProcessInfo.processInfo.environment["STUDY"]!
            if study == "empty" { return AnyView(EmptyView()) }
            if study == "text" { return AnyView(Text("Settings").frame(width: 750, height: 508)) }
            return AnyView(SettingsView(controller: app).ignoresSafeArea())
        }()''')
patch('LightTTSApp.swift', 'delegate?.catalogDidLoad()', '''delegate?.catalogDidLoad()
            Task { @MainActor in await menu.exercise() }''')
with (root / menu).open('a') as stream:
    stream.write(Path('scripts/native/ScreenExercise.swift').read_text())
