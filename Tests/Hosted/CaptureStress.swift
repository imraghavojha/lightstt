import AppKit
import AVFoundation
import CoreAudio
import LightTTSRuntime

/// Injected on a disposable VirtualMac. No speaker output, permission prompts,
/// content log, audio fixture or model is involved in the stall test.
final class CaptureStress: @unchecked Sendable {
    static let shared = CaptureStress()
    private let lock = NSLock()
    private let release = DispatchSemaphore(value: 0)
    private var next = 0
    private var waits = 0
    private var stops = [Bool]()
    func stopped(_ verified: Bool) { lock.withLock { stops.append(verified) } }
    var stopCount: Int { lock.withLock { stops.filter { $0 }.count } }

    private var expired = false
    private var completed: [Int: (Int, Bool)] = [:]
    private let mode = Int(ProcessInfo.processInfo.environment["STALL_KIND"]!)!

    func begin() -> Int {
        lock.withLock {
            next += 1
            return next
        }
    }

    func work(_ id: Int, _ drain: Int) {
        guard id == 1, drain == 30 else { return }
        let index = lock.withLock {
            waits += 1
            return waits
        }
        if mode == 4 {
            // Preserve the prolonged overload fault as well as a single stall.
            Thread.sleep(forTimeInterval: 0.44)
        } else if index == 1 {
            if release.wait(timeout: .now() + .milliseconds(mode == 3 ? 8000 : 1750)) == .timedOut {
                lock.withLock { expired = true }
            }
        }
    }

    func finished(_ id: Int, frames: Int, broken: Bool) {
        lock.withLock {
            precondition(completed[id] == nil)
            completed[id] = (frames, broken)
        }
    }
    private func didFinish(_ id: Int) -> Bool { lock.withLock { completed[id] != nil } }

    @MainActor
    static func check(_ value: Bool, line: Int = #line) {
        if !value {
            print("LAB stress.fault", line)
            fflush(stdout)
            exit(3)
        }
    }

    @MainActor
    static func wait(_ deadline: TimeInterval, line: Int = #line, until: () -> Bool) async {
        let end = ProcessInfo.processInfo.systemUptime + deadline
        while !until() {
            check(ProcessInfo.processInfo.systemUptime < end, line: line)
            try! await Task.sleep(nanoseconds: 20_000_000)
        }
    }

    @MainActor
    static func run(_ app: AppController) async {
        let env = ProcessInfo.processInfo.environment
        check(env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["VIRTUAL_RUNNER"] == "yes")
        check(env["LIGHTTTS_TEST_AUDIO"] == nil && env["LIGHTTTS_TEST_WAV"] == nil)
        check(env["LIGHTTTS_TEST_MODEL"] == "uninstalled")
        check(AVCaptureDevice.authorizationStatus(for: .audio) == .authorized)
        let defaults = UserDefaults.standard
        check(
            defaults.string(forKey: "soundEffects") == "Off"
                && defaults.string(forKey: "recordingSound") == "None")
        check(!defaults.bool(forKey: "increaseMicVolume"))
        let clipboard = NSPasteboard.general.changeCount
        let history = app.history.map(\.id)
        let counter = shared
        let mode = counter.mode
        let original = env["OLD"] == "yes"
        let start = ProcessInfo.processInfo.systemUptime
        app.start()
        await wait(8) { counter.lock.withLock { counter.waits >= 1 } }
        check(app.state == "recording" && app.recordingPanelVisible)
        check(
            app.observedSignal == .silent
                && app.observedDevice
                    == AudioSettings.device(for: "", scope: kAudioDevicePropertyScopeInput)
        )
        let began = ProcessInfo.processInfo.systemUptime
        switch mode {
        case 1: app.cancel()
        case 2, 3: app.stop()
        case 4: break
        default: check(false)
        }
        let blocked = Int((ProcessInfo.processInfo.systemUptime - began) * 1000)
        print(
            "LAB stress.action",
            [original ? 1 : 0, mode, blocked, counter.lock.withLock { counter.expired ? 1 : 0 }])
        fflush(stdout)
        if original {
            check(mode == 1 && counter.lock.withLock { counter.expired } && blocked >= 1000)
        } else {
            check(blocked < 250 && !counter.lock.withLock { counter.expired })
        }
        if mode == 2 {
            check(app.state == "processing")
            app.cancel()
        } else if mode >= 3 {
            await wait(9) { app.state == "error" }
            check(!counter.didFinish(1))
            app.cancel()
        }
        check(app.state == "idle" && !app.recordingPanelVisible)
        if !original {
            await wait(0.75) { counter.stopCount == 1 }
            check(!counter.didFinish(1))
        }
        app.start()
        await wait(6) { app.state == "recording" && app.observedSignal == .silent }
        if !original && mode != 4 {
            check(!counter.lock.withLock { counter.expired })
            counter.release.signal()
        }
        try! await Task.sleep(nanoseconds: 200_000_000)
        check(app.state == "recording" && app.observedSignal == .silent)
        app.cancel()
        check(app.state == "idle" && !app.recordingPanelVisible)
        if !original { await wait(0.75) { counter.stopCount == 2 } }
        await wait(65) { counter.didFinish(1) && counter.didFinish(2) }
        try! await Task.sleep(nanoseconds: 300_000_000)
        let rows = counter.lock.withLock { counter.completed }
        check(rows.count == 2 && rows[1]!.0 > 0 && rows[2]!.0 > 0 && !rows[2]!.1)
        if mode == 4 { check(rows[1]!.1 && counter.lock.withLock { counter.waits > 2 }) }
        check(app.state == "idle" && !app.recordingPanelVisible)
        check(app.history.map(\.id) == history && NSPasteboard.general.changeCount == clipboard)
        print(
            "LAB stress.recovered",
            [
                mode, rows[1]!.0, rows[2]!.0, counter.lock.withLock { counter.waits },
                counter.stopCount,
                Int((ProcessInfo.processInfo.systemUptime - start) * 1000),
            ])
        fflush(stdout)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
