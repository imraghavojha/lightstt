import AppKit
import AVFoundation
import CoreAudio
import LightTTSRuntime

/// Inputs belong to a disposable hosted VM. Never open a physical input,
/// create a consent prompt, enable cues or save the contents of a take.
final class FrameCount: @unchecked Sendable {
    static let shared = FrameCount()
    private let lock = NSLock()
    private var frames: Int = 0
    func record(_ value: Int) { lock.withLock { frames = value } }
    var value: Int { lock.withLock { frames } }
}

@MainActor
enum RouteExercise {
    nonisolated static func trace(_ name: String, _ values: [Int]) {
        print("LAB route." + name, values)
        fflush(stdout)
    }
    static func evidence(_ name: String, _ fields: [Int]) {
        print("LAB route." + name, fields)
        fflush(stdout)
    }
    static func check(_ condition: Bool, line: Int = #line) {
        if !condition {
            evidence("fault", [line])
            exit(2)
        }
    }
    static func pause(_ ms: UInt64) async {
        try! await Task.sleep(nanoseconds: ms * 1_000_000)
    }
    static func wait(_ line: Int = #line, _ condition: () -> Bool) async {
        for _ in 0..<450 {
            if condition() { return }
            await pause(20)
        }
        check(false, line: line)
    }
    static func run(_ app: AppController, menu: MenuBarController) async {
        let env = ProcessInfo.processInfo.environment
        check(env["GITHUB_ACTIONS"] == "true" && env["RUNNER_ENVIRONMENT"] == "github-hosted")
        check(env["LIGHTTTS_TEST_AUDIO"] == nil && env["LIGHTTTS_TEST_WAV"] == nil)
        check(env["LIGHTTTS_TEST_MODEL"] == "uninstalled")
        let defaults = UserDefaults.standard
        check(defaults.string(forKey: "soundEffects") == "Off")
        check(defaults.string(forKey: "recordingSound") == "None")
        check(!defaults.bool(forKey: "increaseMicVolume"))
        let inputs = InputDevice.available
        let authorized = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        let vm = env["VIRTUAL_RUNNER"] == "yes"
        let hasLoop = inputs.filter { $0.id.hasPrefix("BlackHole") }.count
        evidence("environment", [inputs.count, authorized ? 1 : 0, vm ? 1 : 0, hasLoop])
        check(authorized && vm)
        check(inputs.count >= 2)
        for (index,input) in inputs.enumerated() {
            let id = AudioSettings.device(for:input.id,scope:kAudioDevicePropertyScopeInput)!
            var address = AudioObjectPropertyAddress(mSelector:kAudioDevicePropertyTransportType,mScope:kAudioObjectPropertyScopeGlobal,mElement:kAudioObjectPropertyElementMain)
            var transport: UInt32 = 0
            var length: UInt32 = 4
            _ = AudioObjectGetPropertyData(id, &address, 0, nil, &length, &transport)
            var nominal: Double = 0
            length = 8
            address.mSelector = kAudioDevicePropertyNominalSampleRate
            _ = AudioObjectGetPropertyData(id, &address, 0, nil, &length, &nominal)
            let kind = [kAudioDeviceTransportTypeVirtual,kAudioDeviceTransportTypeBuiltIn,kAudioDeviceTransportTypeAggregate].firstIndex(of:transport) ?? 3
            evidence("type",[index,kind,nominal > 0 ? 1 : 0, id == AudioSettings.device(for:"",scope:kAudioDevicePropertyScopeOutput) ? 1 : 0])
        }
        guard let initial = InputDevice.systemDefault else {
            check(false)
            return
        }
        let keys = [""] + inputs.map(\.id)
        let choices = Set(keys)
        await wait { Set(InputCatalogue.shared.choices(for: "").map(\.id)) == choices }
        func choose(_ uid: String) {
            let list = menu.realMicrophones()
            let actual = list.items.compactMap { $0.representedObject as? String }
            let view = SettingsView(controller: app)
            check(actual == view.devices.choices(for: InputSelection.current).map(\.id))
            guard
                let index = list.items.firstIndex(where: { $0.representedObject as? String == uid })
            else {
                check(false)
                return
            }
            list.performActionForItem(at: index)
            let checked = menu.realMicrophones().items.filter { $0.state == .on }
            check(checked.count == 1 && checked[0].representedObject as? String == uid)
            check(
                InputSelection.current == uid && SettingsView(controller: app).selectedInput == uid)
        }
        let initialHistory = app.history.count
        let firstCount = NSPasteboard.general.changeCount
        var takes = 0
        var faults: [Int] = []
        // An absent pin must fail even if the default is healthy. Do not
        // substitute the default, or keep the session stuck in Starting.
        InputSelection.current = "test-missing-input"
        app.start()
        await wait { app.state == "error" }
        check(app.observedDevice == nil)
        app.cancel()
        check(app.state == "idle")
        evidence("missing", [1])
        for (round, index) in [0, 1, 2, 1, 0, 2, 1, 2, 0, 1, 2, 0].enumerated() {
            choose(keys[index])
            guard
                let expected = AudioSettings.device(
                    for: keys[index], scope: kAudioDevicePropertyScopeInput)
            else {
                check(false)
                return
            }
            if round == 6 {
                for n in 0..<12 {
                    choose(keys[n % 3])
                    app.start()
                    await pause(UInt64(n % 4) * 10)
                    app.cancel()
                    check(app.state == "idle" && !app.recordingPanelVisible)
                }
                choose(keys[index])
            }
            FrameCount.shared.record(0)
            let began = ProcessInfo.processInfo.systemUptime
            app.start()
            await wait { app.state == "recording" || app.state == "error" }
            let opened = Int((ProcessInfo.processInfo.systemUptime - began) * 1000)
            if app.state == "error" {
                faults.append(round)
                evidence("failed", [round, index, opened])
                app.cancel()
                continue
            }
            check(app.recordingPanelVisible)
            check(app.observedDevice == expected)
            let routeIsDefault = InputDevice.uid(of: expected) == initial.id
            // A selection while recording applies to the NEXT activation.
            choose(keys[(index + 1) % 3])
            await wait { app.observedSignal != .waiting || app.state == "error" }
            let first = Int((ProcessInfo.processInfo.systemUptime - began) * 1000)
            await pause(510)
            if app.state == "error" {
                faults.append(round)
                evidence("lost", [round, index, first])
                app.cancel()
                continue
            }
            check(app.state == "recording" && app.observedDevice == expected)
            let signal = app.observedSignal
            check(signal == .silent || signal == .receiving)
            check(
                app.inputStatus?.contains(signal == .silent ? "Silent samples" : "Receiving audio")
                    == true)
            app.cancel()
            let frames = FrameCount.shared.value
            check(app.state == "idle" && !app.recordingPanelVisible && frames > 0)
            check(app.observedDevice == nil && app.observedSignal == nil)
            check(initial.id == InputDevice.systemDefault?.id)
            check(
                app.history.count == initialHistory
                    && NSPasteboard.general.changeCount == firstCount)
            evidence(
                "take",
                [
                    round, index, routeIsDefault ? 1 : 0, opened, first, frames,
                    signal == .silent ? 0 : 1,
                ])
            takes += 1
        }
        evidence("total", [takes, faults.count])
        check(takes == 12 && faults.isEmpty)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
