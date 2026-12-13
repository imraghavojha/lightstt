import AVFoundation
import AppKit
import CoreAudio
import LightTTSRuntime

/// The only data leaving the test process are synthetic fixture indices,
/// counts, timing and numeric signal quality checks.
final class SignalWitness: @unchecked Sendable {
    static let shared = SignalWitness()
    private let lock = NSLock()
    private var expected = -1
    private var active: ObjectIdentifier?
    private var result = [Int]()
    private var reported: AudioObjectID?
    func arm(_ index: Int) {
        lock.withLock {
            precondition(active == nil)
            expected = index
            reported = nil
            result = []
        }
    }
    func opened(_ source: HALInput) {
        let device = source.device
        lock.withLock {
            precondition(active == nil && result.isEmpty)
            active = ObjectIdentifier(source)
            guard Int(source.format.sampleRate) == Signature.rates[expected],
                Int(source.format.channelCount) == Signature.channels[expected]
            else { return }
            reported = device
        }
    }
    func drained(_ audio: PCM16k, source: HALInput, frames: Int, gap: Bool) {
        // A rejected open also drains its backend. A zero-length drain
        // from it must never count as the retry's captured signal.
        let index: Int? = lock.withLock {
            guard active == ObjectIdentifier(source) else { return nil }
            active = nil
            return expected
        }
        guard let index else {
            precondition(ProcessInfo.processInfo.environment["INJECT"] == "failure")
            precondition(audio.isEmpty && frames == 0 && !gap)
            print("LAB signals.empty [1]")
            fflush(stdout)
            return
        }
        let row = audio.withSamples { Signature.measure($0, expected: index, frames: frames) }
        lock.withLock {
            precondition(result.isEmpty && expected == index)
            result = row + [gap ? 1 : 0]
        }
    }
    var device: AudioObjectID? { lock.withLock { reported } }
    var measurements: [Int] { lock.withLock { result } }
}

@MainActor enum SignalExercise {
    static func record(_ tag: String, _ numbers: [Int]) {
        print("LAB signals." + tag, numbers)
        fflush(stdout)
    }
    static func check(_ value: Bool, _ line: Int = #line) {
        if !value {
            record("failure", [line])
            exit(1)
        }
    }
    static func wait(_ line: Int = #line, until ready: () -> Bool) async {
        for _ in 0..<500 {
            if ready() { return }
            try! await Task.sleep(nanoseconds: 10_000_000)
        }
        check(false, line)
    }
    static func run(_ app: AppController, menu: MenuBarController) async {
        let env = ProcessInfo.processInfo.environment
        check(env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["VIRTUAL_RUNNER"] == "yes")
        check(env["LIGHTTTS_TEST_AUDIO"] == nil && env["LIGHTTTS_TEST_MODEL"] == "uninstalled")
        check(AVCaptureDevice.authorizationStatus(for: .audio) == .authorized)
        let defaults = UserDefaults.standard
        check(defaults.string(forKey: "recordingSound") == "None")
        check(defaults.string(forKey: "soundEffects") == "Off")
        check(!defaults.bool(forKey: "increaseMicVolume"))
        let witness = SignalWitness.shared
        let original = InputDevice.systemDefault?.id
        let history = app.history.count
        let clipboard = NSPasteboard.general.changeCount
        let keys = (0..<5).map { "org.lighttts.ci.signal." + String($0) }
        check(original != nil && !keys.contains(original!))
        await wait { Set(keys).isSubset(of: InputCatalogue.shared.choices(for: "").map(\.id)) }
        let options = InputCatalogue.shared.choices(for: "").filter { keys.contains($0.id) }
        check(Set(options.map(\.name)).count == 5)
        func choose(_ id: Int) {
            let choices = menu.signalMenu()
            guard
                let i = choices.items.firstIndex(where: {
                    $0.representedObject as? String == keys[id]
                })
            else {
                check(false)
                return
            }
            choices.performActionForItem(at: i)
            check(InputSelection.current == keys[id])
            check(SettingsView(controller: app).header.selectedInput == keys[id])
        }
        let sequence = [0, 1, 3, 2, 4, 3, 1, 4, 2, 0]
        var failures = 0
        var count = 0
        for epoch in 0..<4 {
            for slot in sequence.indices {
                let index = sequence[(slot + epoch) % sequence.count]
                let key = keys[index]
                let expected = AudioSettings.device(for: key, scope: kAudioDevicePropertyScopeInput)
                check(expected != nil)
                choose(index)
                witness.arm(index)
                let start = ProcessInfo.processInfo.systemUptime
                func ms() -> Int { Int((ProcessInfo.processInfo.systemUptime - start) * 1000) }
                app.start()
                await wait { app.state == "recording" || app.state == "error" }
                let opened = ms()
                check(app.state == "recording" && app.recordingPanelVisible)
                check(witness.device == expected && app.observedDevice == expected)
                let desired = index == 4 ? InputHealth.Signal.silent : .receiving
                await wait { app.observedSignal == desired }
                let first = ms()
                let label = options.first { $0.id == key }!.name
                check(app.inputStatus?.hasPrefix(label + " · ") == true)
                choose((index + 1) % 5)
                try! await Task.sleep(nanoseconds: 975_000_000)
                check(app.observedSignal == desired && app.observedDevice == expected)
                app.cancel()
                let canceled = ms()
                check(app.state == "idle" && !app.recordingPanelVisible)
                await wait { !witness.measurements.isEmpty }
                let row = witness.measurements
                record("take", [count, opened, first, canceled, ms()] + row)
                if row[8] != 1 { failures += 1 }
                count += 1
                check(InputDevice.systemDefault?.id == original)
                check(NSPasteboard.general.changeCount == clipboard && app.history.count == history)
            }
        }
        record("totals", [count, failures])
        check(failures == 0 && count == 40)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
