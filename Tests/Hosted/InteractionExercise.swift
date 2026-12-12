@_silgen_name("growth_snapshot")
private func growthSnapshot()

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

    static func require(
        _ value: @autoclosure () -> Bool, _ reason: String = "", line: UInt = #line
    ) {
        guard value() else {
            print("FAULT \(line)")
            fflush(stdout)
            exit(75)
        }
    }

    static func observe(_ id: Int) {
        print("OBSERVE \(id)")
        fflush(stdout)
    }

    static func sent() {
        writes += 1
        let action = afterWrite
        afterWrite = nil
        action?()
    }

    static func step(_ stage: String) {
        if stage.hasPrefix("cancels-") || stage.hasPrefix("settings-") {
            growthSnapshot()
        }
        print("CHECK " + stage)
        fflush(stdout)
    }

    static func delay(_ ms: Int) async {
        try! await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000)
    }

    static func wait(_ seconds: Double = 25, _ predicate: () -> Bool) async {
        let deadline = ProcessInfo.processInfo.systemUptime + seconds
        while !predicate() {
            require(ProcessInfo.processInfo.systemUptime < deadline, "stage timed out")
            await delay(20)
        }
    }

    static func exercise(_ app: AppController, menu: MenuBarController) async {
        let env = ProcessInfo.processInfo.environment
        require(
            env["GITHUB_ACTIONS"] == "true" && env["RUNNER_ENVIRONMENT"] == "github-hosted")
        require(env["LIGHTTTS_TEST_AUDIO"]?.hasSuffix("short.wav") == true)
        require(env["LIGHTTTS_TEST_PASTE"] == "1" && env["LIGHTTTS_TEST_MODEL"] == nil)
        let defaults = UserDefaults.standard
        require(!defaults.bool(forKey: "autoPaste"))
        require(defaults.bool(forKey: "keepModelLoaded"))
        require(defaults.string(forKey: "soundEffects") == "Off")
        require(app.state == "idle" && app.history.isEmpty)
        func recordReport(_ filename: String) {
            let whereTo = URL(fileURLWithPath: env["LAB_REPORTS"]!).appendingPathComponent(filename)
            let snapshot = try! Diagnostics.shared.export()
            require(snapshot.count <= 32_768)
            try! snapshot.write(to: whereTo, options: .atomic)
        }
        step("ready")
        let expected = try! JSONDecoder().decode(
            [String: String].self, from: Data(contentsOf: URL(fileURLWithPath: env["EXPECTED"]!)))
        require(expected.count == 2 && expected.values.allSatisfy { !$0.isEmpty })

        func item(_ name: String) -> (NSMenu, Int) {
            let view = menu.exerciseMenu()
            guard
                let i = view.items.firstIndex(where: {
                    let label = $0.attributedTitle?.string ?? $0.title
                    return label.split(separator: "\t").first.map(String.init) == name
                })
            else { preconditionFailure("missing item") }
            require(view.items[i].isEnabled)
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
            require(items.items.contains { $0.representedObject as? String == id })
            let i = items.items.firstIndex { $0.representedObject as? String == id }!
            require(items.items[i].isEnabled)
            items.performActionForItem(at: i)
            let checked = submenu(name).items.filter { $0.state == .on }
            require(checked.count == 1 && checked[0].representedObject as? String == id)
        }

        func pick(_ id: String) {
            choose("Model", id)
            require(defaults.string(forKey: "selectedModel") == id)
        }

        func start() async {
            let target = ended + 1
            click("Start Recording")
            await wait { app.state == "recording" }
            require(app.recordingPanelVisible && app.recordingPanelJoinsSpaces)
            NSWorkspace.shared.notificationCenter.post(
                name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
            require(app.recordingPanelVisible && app.state == "recording")
            await wait { ended == target }
        }

        func delivered(_ id: String, _ count: Int) async -> HistoryEntry {
            await wait(100) { app.state == "idle" || app.state == "error" }
            observe(4)
            require(app.state == "idle" && !app.recordingPanelVisible)
            require(app.history.count == count && Set(app.history.map(\.id)).count == count)
            let entry = app.history[0]
            require(entry.modelName == app.models.first(where: { $0.id == id })?.name)
            require(entry.text == expected[id])
            require(NSPasteboard.general.string(forType: .string) == expected[id])
            await wait { app.historyAudioURL(entry) != nil }
            observe(5)
            let url = app.historyAudioURL(entry)!
            let disk = try! Data(contentsOf: url)
            let samples = try! AudioFileReader.read(url)
            let bytes = try! Data(contentsOf: URL(fileURLWithPath: env["PCM"]!))
            require(disk.dropFirst(44).elementsEqual(bytes))
            observe(6)
            require(samples.withUnsafeBytes { bytes.elementsEqual($0) })
            return entry
        }

        if env["LAB_ROTATIONS"] == "1" {
            pick(primary)
            await wait(100) { app.exerciseLoaded == primary }
            var ids: Set<UUID> = []
            var last = primary
            for i in 0..<40 {
                let next = last == primary ? alternate : primary
                let mode = (i / 2) % 5
                step("cycle-" + String(i))
                if mode == 0 { pick(next) }
                if mode == 4 {
                    // Let loads begin, then replace them before they finish.
                    for _ in 0..<3 {
                        pick(next)
                        await delay(40)
                        pick(last)
                        await delay(40)
                    }
                    pick(next)
                }
                await start()
                if mode == 1 { pick(next) }
                let expectedID = [2, 3].contains(mode) ? last : next
                if mode == 3 { afterWrite = { pick(next) } }
                let before = NSPasteboard.general.changeCount
                let began = DispatchTime.now().uptimeNanoseconds
                click("Stop Recording")
                if mode == 2 { pick(next) }
                let entry = await delivered(expectedID, i + 1)
                require(NSPasteboard.general.changeCount != before)
                let elapsed = DispatchTime.now().uptimeNanoseconds - began
                require(ids.insert(entry.id).inserted)
                require(writes == i + 1 && afterWrite == nil)
                await wait(100) { app.exerciseLoaded == next }
                let ready = DispatchTime.now().uptimeNanoseconds - began
                print(
                    "ROTATE", i, mode, expectedID == primary ? 0 : 1, elapsed / 1000, ready / 1000)
                fflush(stdout)
                await delay(300)
                step("settled-" + String(i))
                await delay(100)
                last = next
            }
            require(ids == Set(app.history.map(\.id)))
            step("quit")
            click("Quit LightTTS")
            return
        }

        step("capture")
        // The model chosen while recording owns this take. Change again
        // immediately after Stop, before the queued processing task can run.
        await start()
        observe(1)
        pick(alternate)
        observe(2)
        click("Stop Recording")
        require(app.state == "processing" || app.state == "loading")
        pick(primary)
        observe(3)
        let first = await delivered(alternate, 1)
        step("switch-at-stop")
        await wait(100) { app.exerciseLoaded == primary }

        // Change the selection only after the helper command has left the app.
        await start()
        require(app.exerciseLoaded == primary)
        afterWrite = {
            require(app.state == "processing")
            pick(alternate)
        }
        click("Stop Recording")
        let second = await delivered(primary, 2)
        require(afterWrite == nil && first.id != second.id)
        step("switch-in-flight")
        await wait(100) { app.exerciseLoaded == alternate }

        // Reprocess while starting a new take. The second request must not
        // cancel the first, steal its result or write it to the clipboard.
        let lastChange = NSPasteboard.general.changeCount
        afterWrite = {
            require(app.reprocessingHistoryID == second.id)
            app.handleShortcut(true)
            app.handleShortcut(false)
            require(app.state == "starting" || app.state == "recording")
        }
        app.processHistoryAgain(second)
        await wait(100) {
            afterWrite == nil && app.reprocessingHistoryID == nil && app.state == "recording"
        }
        require(app.historyProcessingError == nil)
        require(app.history[0].id == second.id && app.history[0].text == expected[alternate])
        require(NSPasteboard.general.changeCount == lastChange)
        click("Cancel Recording")
        require(app.state == "idle")
        step("concurrent-history")

        // Cancellation after a real helper write must not publish a late reply.
        await start()
        afterWrite = {
            require(app.state == "processing")
            click("Cancel")
        }
        click("Stop Recording")
        await wait(100) { afterWrite == nil && app.state == "idle" }
        await delay(1300)
        require(app.history.count == 2 && NSPasteboard.general.changeCount == lastChange)
        step("cancel-inference")
        await start()
        click("Stop Recording")
        _ = await delivered(alternate, 3)
        require(writes == 5)
        recordReport("switch.json")
        step("recovery")

        for round in 1...50 {
            for _ in 0..<200 {
                app.handleShortcut(true)
                app.handleShortcut(false)
                await wait { app.state == "recording" }
                require(app.recordingPanelVisible)
                app.cancel()
                require(!app.recordingPanelVisible && app.state == "idle")
            }
            await delay(380)
            NSWorkspace.shared.notificationCenter.post(
                name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
            require(!app.recordingPanelVisible && app.history.count == 3 && writes == 5)
            step("cancels-" + String(round * 200))
        }

        // Deliberately end the real helper after verifying it received every
        // byte. No special behavior is added to the app under test.
        let fault = URL(fileURLWithPath: env["LAB_FAULT"]!)
        let pcm = try! Data(contentsOf: URL(fileURLWithPath: env["PCM"]!))
        let changes = NSPasteboard.general.changeCount
        let prior = app.history.map(\.id)
        require(prior.count == 3)
        try! pcm.write(to: fault, options: .atomic)
        await start()
        click("Stop Recording")
        await wait(100) { app.state == "error" }
        require(FileManager.default.fileExists(atPath: fault.appendingPathExtension("read").path))
        require(app.history.count == 4 && Array(app.history.dropFirst().map(\.id)) == prior)
        let failed = app.history[0]
        require(failed.text.isEmpty && failed.mode == "Transcription failed")
        require(NSPasteboard.general.changeCount == changes && writes == 6)
        require(app.message.contains("Library"))
        await wait { app.historyAudioURL(failed) != nil }
        let archive = try! Data(contentsOf: app.historyAudioURL(failed)!)
        require(archive.dropFirst(44).elementsEqual(pcm))
        step("engine-exit")
        if app.state == "error" { app.cancel() }
        app.processHistoryAgain(failed)
        await wait(100) { app.reprocessingHistoryID == nil }
        require(app.historyProcessingError == nil)
        require(app.history.count == 4 && app.history[0].id == failed.id)
        require(
            app.history[0].text == expected[alternate] && app.history[0].mode == "Voice to text")
        require(NSPasteboard.general.changeCount == changes && writes == 7)
        step("retry-failed-take")

        step("devices")
        let headset = InputDevice(id: "fixture-headset", name: "Headset")
        let internalMic = InputDevice(id: "fixture-internal", name: "Internal")
        let catalogue = InputCatalogue.shared
        for device in [internalMic, headset] {
            catalogue.exerciseSet([headset, internalMic], default: device)
            for id in ["", internalMic.id, headset.id] {
                choose("Microphone", id)
                let settings = SettingsView(controller: app)
                require(InputSelection.current == id && settings.header.selectedInput == id)
                let menuIDs = submenu("Microphone").items.compactMap {
                    $0.representedObject as? String
                }
                let settingsIDs = settings.devices.choices(for: id).map(\.id)
                require(menuIDs == settingsIDs && Set(settingsIDs).count == 3)
            }
        }
        catalogue.exerciseSet([internalMic], default: internalMic)
        require(InputSelection.current == headset.id)
        require(catalogue.choices(for: headset.id).contains { $0.id == headset.id })
        choose("Microphone", "")
        step("menu-settings-input")

        for round in 1...100 {
            click("Settings…")
            await delay(300)
            let window = menu.exerciseWindow!
            require(window.isVisible && window.contentView != nil)
            for page in ["Models", "Configuration", "Sound", "Library"] {
                app.selectSettings(page)
                await delay(250)
                window.displayIfNeeded()
                require(window.isVisible && app.settingsSelection == page)
            }
            window.performClose(nil)
            await delay(500)
            require(menu.exerciseWindow?.isVisible != true)
            step("settings-" + String(round))
        }
        recordReport("failure.json")
        step("quit")
        click("Quit LightTTS")
    }
}
