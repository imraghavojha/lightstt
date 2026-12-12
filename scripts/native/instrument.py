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
patch(menu, 'private let inputs = InputCatalogue.shared', '''
    private let preparedInputs: InputCatalogue?
    private var inputs: InputCatalogue { preparedInputs ?? .shared }
''')
patch(menu, 'self.app = app', '''
        let delayed = ["lazy", "both"].contains(ProcessInfo.processInfo.environment["STUDY"]!)
        preparedInputs = delayed ? nil : .shared
        self.app = app''')
patch(menu, 'func windowWillClose(_ notification: Notification) { settingsHost?.rootView = AnyView(EmptyView()) }',
      '''func windowWillClose(_ notification: Notification) {
            settingsHost?.rootView = AnyView(EmptyView())
            if ["release", "both"].contains(ProcessInfo.processInfo.environment["STUDY"]!) {
                window?.contentView = nil
                window = nil
                settingsHost = nil
            }
        }''')
patch('Views/Popup/PopupPresenter.swift', 'panel?.orderOut(nil)', '''panel?.orderOut(nil)
            if ["release", "both"].contains(ProcessInfo.processInfo.environment["STUDY"]!) {
                NSWorkspace.shared.notificationCenter.removeObserver(self)
                NotificationCenter.default.removeObserver(self)
                panel?.contentView = nil
                panel = nil
                hud = nil
            }''')
patch('LightTTSApp.swift', 'delegate?.catalogDidLoad()', '''delegate?.catalogDidLoad()
            Task { @MainActor in await menu.exercise() }''')
with (root / menu).open('a') as stream:
    stream.write(Path('scripts/native/ScreenExercise.swift').read_text())
