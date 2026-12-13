import AppKit
import AVFoundation
import CoreAudio
import LightTTSRuntime

/// Inputs belong to a disposable hosted VM. Never open a physical input,
/// create a consent prompt, enable cues or save the contents of a take.
final class FrameCount: @unchecked Sendable {
    static let shared = FrameCount()
    private let lock = NSLock()
    private var serial = 0
    private var subscriptionsOff = false
    private var wrongDevice = false
    private var reads = 0

    func rejectSubscriptions(_ reject: Bool) { lock.withLock { subscriptionsOff = reject } }
    func replaceDevice(_ replace: Bool) { lock.withLock { wrongDevice = replace } }
    var reject: Bool { lock.withLock { subscriptionsOff } }
    var changed: Bool {
        lock.withLock {
            if subscriptionsOff || wrongDevice { reads += 1 }
            return wrongDevice
        }
    }
    var checks: Int { lock.withLock { reads } }
    private var frames = 0
    private var streams = 0
    private var readback: AudioDeviceID?
    func begin() -> Int {
        lock.withLock {
            serial += 1
            frames = 0
            streams = 0
            readback = nil
            return serial
        }
    }
    func opened(_ id: Int, unit: HALInput) {
        let device = unit.device
        lock.withLock {
            guard id == serial else { return }
            readback = device
            streams = Int(unit.format.channelCount)
        }
    }
    func record(_ id: Int, _ value: Int) {
        lock.withLock { if id == serial { frames = value } }
    }
    var channels: Int { lock.withLock { streams } }
    var device: AudioDeviceID? { lock.withLock { readback } }
    var value: Int { lock.withLock { frames } }
}

@MainActor
enum RouteExercise {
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
    private final class Token: @unchecked Sendable {
        @inline(never) func called() { withExtendedLifetime(self) {} }
    }
    private final class Witness {
        weak var retained: Token?
    }

    /// Drop real observers before a route changes. A successful Remove
    /// status alone failed to prevent retention with a rebridged block.
    private static func subscriptions(_ pin: String) async {
        let queue = DispatchQueue(label: "test.route")
        var group: [Witness] = []
        for i in 0..<200 {
            let id = i.isMultiple(of: 2) ? "" : pin
            guard let route = try? InputDevice.resolve(id) else {
                check(false)
                return
            }
            let ticket = Token()
            let witness = Witness()
            witness.retained = ticket
            let owner = RouteMonitor(route: route, queue: queue) { ticket.called() }
            check(owner.confirmedCount == (route.followsDefault ? 5 : 4))
            group.append(witness)
            withExtendedLifetime(owner) {}
        }
        await wait { group.allSatisfy { $0.retained == nil } }
        evidence("retired", [group.count, group.filter { $0.retained != nil }.count])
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
        guard let initial = InputDevice.systemDefault else {
            check(false)
            return
        }
        await subscriptions(initial.id)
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
                InputSelection.current == uid
                    && SettingsView(controller: app).header.selectedInput == uid)
        }
        let initialHistory = app.history.count
        let firstCount = NSPasteboard.general.changeCount
        var verifiedInputs = [String: Int]()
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
        let order = [0, 1, 2, 1, 0, 2, 1, 2, 0, 1, 2, 0]
        for round in 0..<144 {
            let index = order[round % order.count]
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
            check(app.observedDevice == expected && FrameCount.shared.device == expected)
            let channels = FrameCount.shared.channels
            check(channels > 0)
            if !keys[index].isEmpty { verifiedInputs[keys[index]] = channels }
            let routeIsDefault = InputDevice.uid(of: expected) == initial.id
            // A selection while recording applies to the NEXT activation.
            choose(keys[(index + 1) % 3])
            await wait { app.observedSignal != .waiting || app.state == "error" }
            let first = Int((ProcessInfo.processInfo.systemUptime - began) * 1000)
            await pause(round < 12 ? 510 : UInt64(round % 3) * 40)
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
            check(app.state == "idle" && !app.recordingPanelVisible)
            await wait { FrameCount.shared.value > 0 }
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
        check(takes == 144 && faults.isEmpty)

        // A private aggregate has no effect on the system default. Destroying
        // our own object makes the driver disappear mid-stream. Recreate the
        // same UID to test a returning pin with a new device ID.
        let pin = "test.lighttts." + UUID().uuidString
        for iteration in 0..<6 {
            let pair = iteration >= 4
            let subdevice = inputs[iteration % 2].id
            let components = pair ? [subdevice, inputs[(iteration + 1) % 2].id] : [subdevice]
            let channels = components.reduce(0) { $0 + (verifiedInputs[$1] ?? 0) }
            check(components.allSatisfy { verifiedInputs[$0] != nil })
            let description: [String: Any] = [
                kAudioAggregateDeviceNameKey: "LightTTS disposable fixture",
                kAudioAggregateDeviceUIDKey: pin,
                kAudioAggregateDeviceMainSubDeviceKey: subdevice,
                kAudioAggregateDeviceIsPrivateKey: true,
                kAudioAggregateDeviceSubDeviceListKey: components.map {
                    [kAudioSubDeviceUIDKey: $0]
                },
            ]
            var fixture = AudioObjectID(kAudioObjectUnknown)
            check(
                AudioHardwareCreateAggregateDevice(description as CFDictionary, &fixture) == noErr)
            check(fixture != kAudioObjectUnknown)
            evidence("created", [iteration])
            await wait {
                InputCatalogue.shared.choices(for: "").contains { $0.id == pin }
                    && AudioSettings.device(for: pin, scope: kAudioDevicePropertyScopeInput)
                        == fixture
            }
            choose(pin)
            app.start()
            await wait { app.state == "recording" && app.observedSignal == .silent }
            check(app.observedDevice == fixture && FrameCount.shared.device == fixture)
            let captured = FrameCount.shared.channels
            evidence("channels", [iteration, components.count, channels, captured])
            check(channels == captured)
            await pause(120)
            check(app.observedDevice == fixture && app.observedSignal == .silent)
            let removed = ProcessInfo.processInfo.systemUptime
            check(AudioHardwareDestroyAggregateDevice(fixture) == noErr)
            await wait { app.state == "error" }
            await wait { FrameCount.shared.value > 0 }
            let elapsed = Int((ProcessInfo.processInfo.systemUptime - removed) * 1000)
            check(InputSelection.current == pin && app.observedDevice == nil)
            check(initial.id == InputDevice.systemDefault?.id)
            check(
                app.history.count == initialHistory
                    && NSPasteboard.general.changeCount == firstCount)
            await wait {
                let current = InputCatalogue.shared.choices(for: pin)
                return current.contains { $0.id == pin && $0.name == "Unavailable microphone" }
            }
            app.cancel()
            choose("")
            app.start()
            await wait { app.state == "recording" && app.observedSignal == .silent }
            check(
                app.observedDevice
                    == AudioSettings.device(for: "", scope: kAudioDevicePropertyScopeInput))
            app.cancel()
            check(
                app.state == "idle" && app.history.count == initialHistory
                    && NSPasteboard.general.changeCount == firstCount)
            evidence("recovered", [iteration, elapsed])
        }
        evidence("unplug", [6])

        // A simulated readback fault while the actual VM input continues
        // to deliver packets. Only this capture's listener registration and
        // route query result are faulted. Do not touch any system preferences.
        // Then reproduce a changed identity immediately before Stop while
        // registration succeeded but no change callback has arrived yet.
        for step in 0..<7 {
            let probe = FrameCount.shared
            probe.rejectSubscriptions(step < 4)
            choose(keys[step % 3])
            app.start()
            await wait { app.state == "recording" && app.observedSignal == .silent }
            await pause(step < 4 ? 150 : 650)
            let start = ProcessInfo.processInfo.systemUptime
            let before = probe.checks
            probe.replaceDevice(true)
            if step % 2 == 1 || step >= 4 { app.stop() }
            await wait { app.state == "error" }
            let elapsed = Int((ProcessInfo.processInfo.systemUptime - start) * 1000)
            let extra = probe.checks - before
            evidence("read", [step, extra, app.message.contains("silent") ? 1 : 0])
            check(extra > 0 && app.observedDevice == nil && elapsed < 2000)
            check(app.message.contains("interrupted") || app.message.contains("disconnected"))
            check(
                probe.value > 0 && app.history.count == initialHistory
                    && NSPasteboard.general.changeCount == firstCount)
            probe.replaceDevice(false)
            probe.rejectSubscriptions(false)
            app.cancel()
            choose(keys[(step + 1) % 3])
            app.start()
            await wait { app.state == "recording" && app.observedSignal == .silent }
            app.cancel()
            check(app.state == "idle" && !app.recordingPanelVisible)
            evidence("watch", [step, elapsed, extra])
        }
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
