import AppKit
import Foundation
import LightTTSCore
import LightTTSRuntime

/// Compiled into a disposable package only. The production target has no switch
/// that can install a driver, change permission state or receive these callbacks.
@MainActor
enum HostedInteraction {
    static var ended = 0
    static var writes = 0
    static var afterWrite: (() -> Void)?
    static let primary = "parakeet-v3"
    static let alternate = "whisper-tiny.en"

    static func sent() {
        writes += 1
        let action = afterWrite
        afterWrite = nil
        action?()
    }

    static func step(_ stage: String) {
        print("CHECK " + stage)
        fflush(stdout)
    }

    static func delay(_ ms: Int) async {
        try! await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000)
    }

    static func wait(_ seconds: Double = 25, _ predicate: () -> Bool) async {
        let deadline = ProcessInfo.processInfo.systemUptime + seconds
        while !predicate() {
            precondition(ProcessInfo.processInfo.systemUptime < deadline, "stage timed out")
            await delay(20)
        }
    }

    static func exercise(_ app: AppController, menu: MenuBarController) async {
        let env = ProcessInfo.processInfo.environment
        precondition(
            env["GITHUB_ACTIONS"] == "true" && env["RUNNER_ENVIRONMENT"] == "github-hosted")
        precondition(env["LIGHTTTS_TEST_AUDIO"]?.hasSuffix("short.wav") == true)
        precondition(env["LIGHTTTS_TEST_PASTE"] == "1" && env["LIGHTTTS_TEST_MODEL"] == nil)
        let defaults = UserDefaults.standard
        precondition(!defaults.bool(forKey: "autoPaste"))
        precondition(defaults.bool(forKey: "keepModelLoaded"))
        precondition(defaults.string(forKey: "soundEffects") == "Off")
        precondition(app.state == "idle" && app.history.isEmpty)
        step("ready")
        let expected = try! JSONDecoder().decode(
            [String: String].self, from: Data(contentsOf: URL(fileURLWithPath: env["EXPECTED"]!)))
        precondition(expected.count == 2 && expected.values.allSatisfy { !$0.isEmpty })

        func item(_ name: String) -> (NSMenu, Int) {
            let view = menu.exerciseMenu()
            guard
                let i = view.items.firstIndex(where: {
                    let label = $0.attributedTitle?.string ?? $0.title
                    return label.split(separator: "\t").first.map(String.init) == name
                })
            else { preconditionFailure("missing item") }
            precondition(view.items[i].isEnabled)
            return (view, i)
        }

        func click(_ name: String) {
            let (view, i) = item(name)
            view.performActionForItem(at: i)
        }

        func submenu(_ name: String) -> NSMenu {
            let (view, i) = item(name)
            return view.items[i].submenu!
        }

        func choose(_ name: String, _ id: String) {
            let items = submenu(name)
            let i = items.items.firstIndex { $0.representedObject as? String == id }!
            precondition(items.items[i].isEnabled)
            items.performActionForItem(at: i)
            let checked = submenu(name).items.filter { $0.state == .on }
            precondition(checked.count == 1 && checked[0].representedObject as? String == id)
        }

        func pick(_ id: String) {
            choose("Model", id)
            precondition(defaults.string(forKey: "selectedModel") == id)
        }

        func start() async {
            let target = ended + 1
            click("Start Recording")
            await wait { app.state == "recording" }
            precondition(app.recordingPanelVisible && app.recordingPanelJoinsSpaces)
            NSWorkspace.shared.notificationCenter.post(
                name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
            precondition(app.recordingPanelVisible && app.state == "recording")
            await wait { ended == target }
        }

        func delivered(_ id: String, _ count: Int) async -> HistoryEntry {
            await wait(100) { app.state == "idle" || app.state == "error" }
            precondition(app.state == "idle" && !app.recordingPanelVisible)
            precondition(app.history.count == count && Set(app.history.map(\.id)).count == count)
            let entry = app.history[0]
            precondition(entry.modelName == app.models.first(where: { $0.id == id })?.name)
            precondition(entry.text == expected[id])
            precondition(NSPasteboard.general.string(forType: .string) == expected[id])
            await wait { app.historyAudioURL(entry) != nil }
            let samples = try! AudioFileReader.read(app.historyAudioURL(entry)!)
            let bytes = try! Data(contentsOf: URL(fileURLWithPath: env["PCM"]!))
            precondition(samples.withUnsafeBytes { bytes.elementsEqual($0) })
            return entry
        }

        step("capture")
        // The model chosen while recording owns this take. Change again
        // immediately after Stop, before the queued processing task can run.
        await start()
        pick(alternate)
        click("Stop Recording")
        precondition(app.state == "processing" || app.state == "loading")
        pick(primary)
        let first = await delivered(alternate, 1)
        step("switch-at-stop")
        await wait(100) { app.exerciseLoaded == primary }

        // Change the selection only after the helper command has left the app.
        await start()
        precondition(app.exerciseLoaded == primary)
        afterWrite = {
            precondition(app.state == "processing")
            pick(alternate)
        }
        click("Stop Recording")
        let second = await delivered(primary, 2)
        precondition(afterWrite == nil && first.id != second.id)
        step("switch-in-flight")
        await wait(100) { app.exerciseLoaded == alternate }

        // Reprocess while starting a new take. The second request must not
        // cancel the first, steal its result or write it to the clipboard.
        let lastChange = NSPasteboard.general.changeCount
        afterWrite = {
            precondition(app.reprocessingHistoryID == second.id)
            app.handleShortcut(true)
            app.handleShortcut(false)
            precondition(app.state == "starting" || app.state == "recording")
        }
        app.processHistoryAgain(second)
        await wait(100) {
            afterWrite == nil && app.reprocessingHistoryID == nil && app.state == "recording"
        }
        precondition(app.historyProcessingError == nil)
        precondition(app.history[0].id == second.id && app.history[0].text == expected[alternate])
        precondition(NSPasteboard.general.changeCount == lastChange)
        click("Cancel Recording")
        precondition(app.state == "idle")
        step("concurrent-history")

        // Cancellation after a real helper write must not publish a late reply.
        await start()
        afterWrite = {
            precondition(app.state == "processing")
            click("Cancel")
        }
        click("Stop Recording")
        await wait(100) { afterWrite == nil && app.state == "idle" }
        await delay(1300)
        precondition(app.history.count == 2 && NSPasteboard.general.changeCount == lastChange)
        step("cancel-inference")
        await start()
        click("Stop Recording")
        _ = await delivered(alternate, 3)
        precondition(writes == 5)
        step("recovery")

        for round in 1...5 {
            for _ in 0..<200 {
                app.handleShortcut(true)
                app.handleShortcut(false)
                await wait { app.state == "recording" }
                precondition(app.recordingPanelVisible)
                app.cancel()
                precondition(!app.recordingPanelVisible && app.state == "idle")
            }
            await delay(380)
            NSWorkspace.shared.notificationCenter.post(
                name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
            precondition(!app.recordingPanelVisible && app.history.count == 3 && writes == 5)
            step("cancels-" + String(round * 200))
        }

        step("devices")
        let headset = InputDevice(id: "fixture-headset", name: "Headset")
        let internalMic = InputDevice(id: "fixture-internal", name: "Internal")
        let catalogue = InputCatalogue.shared
        for device in [internalMic, headset] {
            catalogue.exerciseSet([headset, internalMic], default: device)
            for id in ["", internalMic.id, headset.id] {
                choose("Microphone", id)
                let settings = SettingsView(controller: app)
                precondition(InputSelection.current == id && settings.selectedInput == id)
                let menuIDs = submenu("Microphone").items.compactMap {
                    $0.representedObject as? String
                }
                let settingsIDs = settings.devices.choices(for: id).map(\.id)
                precondition(menuIDs == settingsIDs && Set(settingsIDs).count == 3)
            }
        }
        catalogue.exerciseSet([internalMic], default: internalMic)
        precondition(InputSelection.current == headset.id)
        precondition(catalogue.choices(for: headset.id).contains { $0.id == headset.id })
        choose("Microphone", "")
        step("menu-settings-input")

        for round in 1...3 {
            click("Settings…")
            await delay(300)
            let window = menu.exerciseWindow!
            precondition(window.isVisible && window.contentView != nil)
            for page in ["Models", "Configuration", "Sound", "Library"] {
                app.selectSettings(page)
                await delay(250)
                window.displayIfNeeded()
                precondition(window.isVisible && app.settingsSelection == page)
            }
            window.performClose(nil)
            await delay(500)
            precondition(menu.exerciseWindow?.isVisible != true)
            step("settings-" + String(round))
        }
        step("quit")
        click("Quit LightTTS")
    }
}
