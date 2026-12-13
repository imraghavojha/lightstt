"""Add observations to a disposable source tree, never to a distributed app."""
from pathlib import Path
from shutil import copyfile
import sys

root = Path(sys.argv[1]) / 'Sources/LightTTS'
assert root.resolve() != Path('Sources/LightTTS').resolve()


def replace(path, before, after):
    path = root/path
    code = path.read_text()
    assert code.count(before) == 1, f'verify hook for {path.name}'
    path.write_text(code.replace(before, after))


def extend(path, code):
    path = root/path
    path.write_text(path.read_text() + '\n' + code)


copyfile('Tests/Hosted/InteractionExercise.swift', root/'InteractionExercise.swift')
replace('LightTTSApp.swift', 'delegate?.catalogDidLoad()', '''delegate?.catalogDidLoad()
            if let controller {
                Task { @MainActor in await HostedInteraction.exercise(controller, menu: menu) }
            }''')
replace('AppController.swift', 'self.isTestAudio ? nil : rawSamples', 'rawSamples')
replace('History/HistoryLibrary.swift',
        'FileManager.default.temporaryDirectory.appendingPathComponent(\n                "LightTTS-Fixture", isDirectory: true)',
        'URL(fileURLWithPath: ProcessInfo.processInfo.environment["LAB_HISTORY"]!, isDirectory: true)')
extend('AppController.swift', '''extension AppController {
    func exerciseRefresh() { modelSession.warmOnAC() }
    var exerciseWarming: String? { modelSession.engine.snapshot.warming?.modelID }
    var exerciseLoaded: String? { modelSession.engine.snapshot.loaded?.modelID }
}''')
extend('Views/Settings/SettingsWindowPresenter.swift', '''extension SettingsWindowPresenter {
    var exerciseWindow: NSWindow? { window }
}''')
extend('Views/MenuBar/MenuBarController.swift', '''extension MenuBarController {
    var exerciseWindow: NSWindow? { settings.exerciseWindow }
    func exerciseMenu() -> NSMenu {
        menuNeedsUpdate(menu)
        return menu
    }
}''')
extend('InputDevices.swift', '''extension InputCatalogue {
    func exerciseSet(_ devices: [InputDevice], default selected: InputDevice) {
        inventory = InputInventory(available: devices, systemDefault: selected)
    }
}''')
replace('AudioCapture.swift', 'Thread.sleep(forTimeInterval: Double(buffer.frameLength) / 16000)',
        '''if file.framePosition == file.length {
                        DispatchQueue.main.async { HostedInteraction.ended += 1 }
                    }
                    Thread.sleep(forTimeInterval: Double(buffer.frameLength) / 16000)''')
replace('Platform/macOS/Transcription/HelperLauncher.swift', '        return pid',
        '''        DispatchQueue.main.async { HostedInteraction.launches += 1 }
        return pid''')
replace('HelperEngine.swift', 'LaunchTrace.mark("helper-request-write-end")',
        '''LaunchTrace.mark("helper-request-write-end")
                        if action == "transcribe" {
                            DispatchQueue.main.async { HostedInteraction.sent() }
                        }''')
replace('../LightTTSEngine/Helper.swift', 'trace("helper-pcm-read-end")',
        '''trace("helper-pcm-read-end")
                    if let path = ProcessInfo.processInfo.environment["LAB_FAULT"],
                        FileManager.default.fileExists(atPath: path) {
                        let marker = URL(fileURLWithPath: path)
                        let expected = try Data(contentsOf: marker)
                        guard samples.withUnsafeBytes({ expected.elementsEqual($0) })
                        else { exit(66) }
                        try FileManager.default.moveItem(at: marker, to: marker.appendingPathExtension("read"))
                        exit(65)
                    }''')
copyfile('Tests/Hosted/DeliveryStall.swift', root/'DeliveryStall.swift')
replace('InteractionExercise.swift', 'let defaults = UserDefaults.standard',
        '''if env["LAB_STALL"] == "1" {
            await DeliveryStall.run(app)
            return
        }
        let defaults = UserDefaults.standard''')
replace('Platform/macOS/Insertion/NativeInsertionBridge.swift',
        'let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier',
        '''if DeliveryStall.armed { return DeliveryStall.ticket() }
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier''')
replace('Platform/macOS/Capture/CaptureStorage.swift', 'let size = length',
        '''let size = length
        FixtureOwnership.shared.mapped()''')
replace('Platform/macOS/Capture/CaptureStorage.swift', 'ptr, _ in munmap(ptr, size)',
        '''ptr, _ in
            precondition(munmap(ptr, size) == 0)
            FixtureOwnership.shared.unmapped()''')
replace('Platform/macOS/Capture/NativeCaptureBridge.swift', 'private var capture: AudioCapture?',
        '''private var capture: AudioCapture?
    deinit { FixtureOwnership.shared.dropped() }''')
