import AppKit
import AVFoundation
import CoreAudio
import LightTTSRuntime
import LightTTSCore

@MainActor enum Profile {
    private static let key = "org.lighttts.ci.signal.3"
    private static let control = "org.lighttts.ci.signal.0"
    private static let record = SignalExercise.record
    private static let scope = kAudioDevicePropertyScopeInput
    private static func check(_ value: Bool, _ line: Int = #line) {
        SignalExercise.check(value, line)
    }
    private static func direct(_ uid: String) -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyTranslateUIDToDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        let value = uid as CFString
        var result: AudioDeviceID = 0
        var bytes = UInt32(MemoryLayout.size(ofValue: result))
        let status = withUnsafePointer(to: value) {
            AudioObjectGetPropertyData(
                AudioObjectID(kAudioObjectSystemObject), &address,
                UInt32(MemoryLayout<CFString>.size), $0, &bytes, &result)
        }
        guard status == noErr, result != kAudioObjectUnknown, InputDevice.uid(of: result) == uid
        else { return nil }
        return result
    }
    private static func lookupCost() {
        let uids = (0..<5).map { "org.lighttts.ci.signal." + String($0) }
        let expected = uids.map { direct($0) }
        check(Set(expected.compactMap { $0 }).count == 5)
        for epoch in 0..<12 {
            for pass in 0..<2 {
                let variant = (epoch + pass) % 2
                var ok = 0
                var usage = rusage()
                func cpu() -> Int {
                    check(getrusage(RUSAGE_SELF, &usage) == 0)
                    return Int(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec) * 1_000_000
                        + Int(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec)
                }
                let cs = cpu()
                let t = DispatchTime.now().uptimeNanoseconds
                for _ in 0..<80 {
                    for (i, name) in uids.enumerated() {
                        let found =
                            variant == 0
                            ? AudioSettings.enumerateDevices()?.first {
                                InputDevice.uid(of: $0) == name
                            } : AudioSettings.device(for: name, scope: scope)
                        if found == expected[i] { ok += 1 }
                    }
                }
                let elapsed = DispatchTime.now().uptimeNanoseconds - t
                record("lookup", [epoch, variant, ok, Int(elapsed), cpu() - cs])
                check(ok == 400)
            }
        }
    }

    private static func change(_ command: String) {
        guard let id = direct(control), InputDevice.uid(of: id) == control else { exit(5) }
        var address = AudioObjectPropertyAddress(
            mSelector: 0x6c74_7370, mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        let value = command as CFString
        check(AudioObjectHasProperty(id, &address))
        let result = withUnsafePointer(to: value) {
            AudioObjectSetPropertyData(
                id, &address, 0, nil, UInt32(MemoryLayout<CFString>.size), $0)
        }
        if result != noErr { record("request", [Int(result)]) }
        check(result == noErr)
    }

    private static func readback(_ id: AudioDeviceID) -> [Int] {
        var address = AudioObjectPropertyAddress(
            mSelector: 0x6c74_7370, mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var value = "" as CFString
        var size = UInt32(MemoryLayout<CFString>.size)
        let status = withUnsafeMutablePointer(to: &value) {
            AudioObjectGetPropertyData(direct(control)!, &address, 0, nil, &size, $0)
        }
        check(status == noErr)
        var flag: UInt32 = 2
        size = 4
        address.mSelector = kAudioDevicePropertyDeviceIsAlive
        let result = AudioObjectGetPropertyData(id, &address, 0, nil, &size, &flag)
        return [value as String == "alive" ? 1 : 0, Int(result), Int(flag)]
    }

    static func run(_ app: AppController, menu: MenuBarController) async {
        let env = ProcessInfo.processInfo.environment
        check(env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["VIRTUAL_RUNNER"] == "yes")
        check(env["LIGHTTTS_TEST_AUDIO"] == nil && env["LIGHTTTS_TEST_MODEL"] == "uninstalled")
        check(AVCaptureDevice.authorizationStatus(for: .audio) == .authorized)
        let defaults = UserDefaults.standard
        check(
            defaults.string(forKey: "recordingSound") == "None"
                && defaults.string(forKey: "soundEffects") == "Off")
        check(!defaults.bool(forKey: "increaseMicVolume"))
        let original = InputDevice.systemDefault?.id
        check(original != nil && original != key)
        let id = direct(key)
        check(id != nil)
        let catalogue = InputCatalogue.shared
        InputSelection.current = key
        func inventory() -> String? { catalogue.choices(for: key).first { $0.id == key }?.name }
        func independent() -> String? {
            InputInventory(
                available: InputDevice.available, systemDefault: InputDevice.systemDefault
            )
            .choices(for: key).first { $0.id == key }?.name
        }
        await SignalExercise.wait {
            inventory() == independent() && inventory() != "Unavailable microphone"
        }
        let originalName = inventory()
        check(originalName != nil)
        record("begin", [0])
        lookupCost()
        var failures = 0
        let actions = ["rename", "reset", "remove", "add", "sleep", "wake"]
        for (index, cmd) in actions.enumerated() {
            let expected =
                index % 2 == 1
                ? originalName : (index == 0 ? "Updated profile" : "Unavailable microphone")
            record("request", [index, 0])
            change(cmd)
            record("request", [index, 1])
            let start = ProcessInfo.processInfo.systemUptime
            func ms() -> Int { Int((ProcessInfo.processInfo.systemUptime - start) * 1000) }
            let raw = Task.detached { [key] in
                for _ in 0..<100 {
                    let found = InputInventory(
                        available: InputDevice.available, systemDefault: InputDevice.systemDefault
                    ).choices(for: key).first { $0.id == key }?.name
                    if found == expected { return true }
                    try! await Task.sleep(nanoseconds: 20_000_000)
                }
                return false
            }
            let pulse = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 800_000_000)
                if !Task.isCancelled {
                    record("waiting", [index, inventory() == expected ? 1 : 0])
                }
            }
            let observed = await raw.value
            pulse.cancel()
            let delay = ms()
            for _ in 0..<75 {
                if inventory() == expected { break }
                try! await Task.sleep(nanoseconds: 20_000_000)
            }
            record("request", [index, 2])
            let visible = menu.signalMenu().items.filter { $0.state == .on }
            let menuOK =
                visible.count == 1 && visible.first?.title == expected
                && visible.first?.representedObject as? String == key
            let settings = SettingsView(controller: app).header
            let settingsOK = settings.selectedInput == key && inventory() == expected
            let hardware = direct(key)
            let state = readback(hardware ?? id!)
            if index == 4 {
                // Both the internal driver and the public device inventory
                // must report the disappearance. The pin remains selected.
                check(state[0] == 0 && hardware == nil)
            } else {
                check(state == [1, 0, 1])
                check(index == 5 ? hardware != nil : hardware == id)
            }
            record(
                "change",
                [
                    index, delay, ms(), observed ? 1 : 0, menuOK ? 1 : 0, settingsOK ? 1 : 0,
                    direct(key) == id ? 1 : 0,
                ] + state)
            check(InputDevice.systemDefault?.id == original && InputSelection.current == key)
            if !(observed && settingsOK && menuOK) { failures += 1 }
        }
        record("inventory", [actions.count, failures])
        check(failures == 0)
        await interrupted(app, menu: menu)
        await lateInput(app)
        record("profile", [actions.count, failures])
        check(failures == 0)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }

    private static func interrupted(_ app: AppController, menu: MenuBarController) async {
        let baseline = app.history.count
        let clipboard = NSPasteboard.general.changeCount
        let witness = SignalWitness.shared
        let catalogue = InputCatalogue.shared
        func listed(_ name: String) -> Bool {
            catalogue.choices(for: "").contains { $0.id == name }
        }
        func begin(_ index: Int) async {
            let uid = "org.lighttts.ci.signal." + String(index)
            await SignalExercise.wait { listed(uid) }
            let options = menu.signalMenu()
            let i = options.items.firstIndex { $0.representedObject as? String == uid }
            check(i != nil)
            options.performActionForItem(at: i!)
            check(
                InputSelection.current == uid
                    && SettingsView(controller: app).header.selectedInput == uid)
            witness.arm(index)
            app.start()
            await SignalExercise.wait { app.observedSignal == .receiving || app.state == "error" }
            check(app.state == "recording" && app.recordingPanelVisible)
            check(app.observedDevice == direct(uid) && witness.device == direct(uid))
            try! await Task.sleep(nanoseconds: 955_000_000)
        }
        func cancel() async {
            app.cancel()
            await SignalExercise.wait { !witness.measurements.isEmpty }
            record(
                "cancel",
                witness.measurements + [
                    app.state == "idle" ? 1 : 0, app.recordingPanelVisible ? 1 : 0,
                ])
            check(witness.measurements[8] == 1 && app.state == "idle" && !app.recordingPanelVisible)
        }
        for (step, operation) in ["remove", "sleep", "remove", "sleep"].enumerated() {
            await begin(3)
            let t = ProcessInfo.processInfo.systemUptime
            change(operation)
            await SignalExercise.wait { app.state == "error" }
            let delay = Int((ProcessInfo.processInfo.systemUptime - t) * 1_000)
            await SignalExercise.wait { !listed(key) && !witness.measurements.isEmpty }
            check(
                app.observedDevice == nil && app.observedSignal == nil
                    && InputSelection.current == key)
            record("cut", witness.measurements)
            check(witness.measurements[8] == 1)
            check(app.history.count == baseline + step + 1)
            let entry = app.history[0]
            check(entry.mode == "Interrupted recording" && entry.text.isEmpty)
            await SignalExercise.wait { app.historyAudioURL(entry) != nil }
            let saved = try! AudioFileReader.read(app.historyAudioURL(entry)!)
            check(
                saved.withUnsafeBufferPointer {
                    Signature.measure($0, expected: 3, frames: witness.measurements[1])
                } == Array(witness.measurements.prefix(9)))
            check(saved.withUnsafeBufferPointer { Data(buffer: $0) } == witness.captured)
            app.cancel()
            await begin(0)
            await cancel()
            change(operation == "remove" ? "add" : "wake")
            await begin(3)
            await cancel()
            check(
                NSPasteboard.general.changeCount == clipboard
                    && app.history.count == baseline + step + 1)
            record("recovered", [step, delay, saved.count])
        }
    }
    private static func lateInput(_ app: AppController) async {
        let prior = app.history.count
        let board = NSPasteboard.general.changeCount
        let witness = SignalWitness.shared
        func listed() -> Bool {
            InputCatalogue.shared.choices(for: "").contains { $0.id == key }
        }
        var failed = 0
        for (index, delay) in [780, 1020, 670, 850, 920, 725].enumerated() {
            check(InputSelection.current == key && listed())
            witness.arm(3)
            change("remove")
            await SignalExercise.wait { !listed() }
            let route = direct(key)
            check(route != nil && InputSelection.current == key)
            app.start()
            try! await Task.sleep(nanoseconds: UInt64(delay) * 1_000_000)
            let cancel = index % 3 == 1
            if cancel { app.cancel() }
            let waiting = app.state == "starting" && app.observedDevice == nil
            let start = DispatchTime.now().uptimeNanoseconds
            change("add")
            await SignalExercise.wait { listed() }
            if cancel {
                try! await Task.sleep(nanoseconds: 450_000_000)
                check(app.state == "idle" && app.observedDevice == nil && witness.device == nil)
            } else {
                await SignalExercise.wait {
                    app.observedSignal == .receiving || app.state == "error"
                }
            }
            let elapsed = Int((DispatchTime.now().uptimeNanoseconds - start) / 1_000_000)
            let opened =
                app.state == "recording" && app.observedSignal == .receiving
                && app.observedDevice == route && witness.device == route
            record(
                "late", [index, delay, cancel ? 1 : 0, waiting ? 1 : 0, opened ? 1 : 0, elapsed])
            if !cancel && (!waiting || !opened) { failed += 1 }
            if opened { try! await Task.sleep(nanoseconds: 1_000_000_000) }
            app.cancel()
            if opened {
                await SignalExercise.wait { !witness.measurements.isEmpty }
                check(witness.measurements[8] == 1)
            }
            check(
                InputSelection.current == key && app.history.count == prior
                    && NSPasteboard.general.changeCount == board)
        }
        check(failed == 0)
    }

}
