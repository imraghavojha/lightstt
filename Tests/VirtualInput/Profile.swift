import AppKit
import AVFoundation
import CoreAudio
import LightTTSRuntime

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
            record(
                "change",
                [
                    index, delay, ms(), observed ? 1 : 0, menuOK ? 1 : 0, settingsOK ? 1 : 0,
                    direct(key) == id ? 1 : 0,
                ] + readback(id!))
            check(InputDevice.systemDefault?.id == original && InputSelection.current == key)
            if !(observed && settingsOK && menuOK) { failures += 1 }
        }
        record("profile", [actions.count, failures])
        check(failures == 0)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
