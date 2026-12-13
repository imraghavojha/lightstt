import AppKit
import CoreAudio
import Foundation
import LightTTSRuntime

/// Only the custom control of the input-only silent fixture. No reads or
/// writes to volume properties of any default device or any output.
@MainActor
enum Levels {
    private static let uid = "org.lighttts.ci.signal.4"
    private static let scope = kAudioDevicePropertyScopeInput
    private static let check = SignalExercise.check
    private static let record = SignalExercise.record
    private static func require(_ value: Bool, _ line: Int = #line) {
        check(value, line)
    }
    private static func address() -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar, mScope: scope,
            mElement: kAudioObjectPropertyElementMain)
    }

    private static func read(_ id: AudioDeviceID) -> Float {
        require(InputDevice.uid(of: id) == uid && InputDevice.systemDefault?.id != uid)
        var whereTo = address()
        var size: UInt32 = 4
        var value: Float = -1
        let status = AudioObjectGetPropertyData(id, &whereTo, 0, nil, &size, &value)
        require(status == noErr && size == 4 && (0...1).contains(value))
        return value
    }

    private static func write(_ id: AudioDeviceID, _ level: Float) async -> Float {
        require(InputDevice.uid(of: id) == uid && InputDevice.systemDefault?.id != uid)
        var whereTo = address()
        var value = level
        let code = AudioObjectSetPropertyData(id, &whereTo, 0, nil, 4, &value)
        require(code == noErr)
        await SignalExercise.wait { abs(read(id) - level) < 0.03 }
        try! await Task.sleep(nanoseconds: 150_000_000)
        return read(id)
    }

    static func run(_ app: AppController, menu: MenuBarController) async {
        let env = ProcessInfo.processInfo.environment
        require(env["VIRTUAL_RUNNER"] == "yes" && env["RUNNER_ENVIRONMENT"] == "github-hosted")
        require(env["LIGHTTTS_TEST_AUDIO"] == nil && env["LEVELS"] == "1")
        guard let id = AudioSettings.device(for: uid, scope: scope) else { exit(3) }
        require(InputDevice.uid(of: id) == uid && InputDevice.systemDefault?.id != uid)
        let original = read(id)
        let live = RouteIdentity(selection: uid, device: id, uid: uid)!
        let stale = RouteIdentity(selection: "removed", device: id, uid: "removed")!
        let moved = RouteIdentity(selection: "", device: id, uid: uid)!
        require(SystemVolume(input: stale, queue: .main) == nil)
        require(SystemVolume(input: moved, queue: .main) == nil)
        require(SystemVolume(input: live, queue: .main)?.fixtureChannels == 1)
        require(read(id) == original)
        record("stale", [2])
        var failures = 0
        for i in 0..<36 {
            let base = await write(id, [Float(0.6), 0.8, 0.45, 0.7][i / 9])
            let mode = i % 3
            let change = i / 3 % 3
            let gain: Float? = mode == 0 ? nil : mode == 1 ? 0.3 : 0
            guard let session = SystemVolume(input: live, queue: .main)
            else { exit(4) }
            let verified = session.start(factor: gain)
            try! await Task.sleep(nanoseconds: 80_000_000)
            let observed = read(id)
            var expected = base
            if change > 0 { expected = await write(id, 0.35) }
            // Returning to the app's value after another adjustment must
            // not transfer ownership of this control back to the app.
            if change == 2 { expected = await write(id, observed) }
            session.restore()
            try! await Task.sleep(nanoseconds: 90_000_000)
            let final = read(id)
            let matched =
                verified && abs(observed - (gain.map { base * $0 } ?? 1)) < 0.05
                && final == expected
            record(
                "adjusted",
                [i, verified ? 1 : 0, matched ? 1 : 0]
                    + [base, observed, expected, final].map { Int($0 * 10000) })
            if !matched { failures += 1 }
        }
        require(UserDefaults.standard.string(forKey: "soundEffects") == "Off")
        require(UserDefaults.standard.string(forKey: "recordingSound") == "None")
        require(UserDefaults.standard.bool(forKey: "increaseMicVolume"))
        let witness = LevelWitness.shared
        let history = app.history.count
        let clipboard = NSPasteboard.general.changeCount
        func begin() async {
            InputSelection.current = uid
            witness.arm()
            app.start()
            await SignalExercise.wait { app.observedSignal == .silent }
            require(app.state == "recording" && app.observedDevice == id && witness.device == id)
            await SignalExercise.wait { read(id) == 1 }
            try! await Task.sleep(nanoseconds: 100_000_000)
        }
        for i in 0..<12 {
            let base = await write(id, i.isMultiple(of: 2) ? 0.7 : 0.55)
            await begin()
            if i >= 6 {
                app.cancel()
                require(!app.recordingPanelVisible && app.state == "idle")
                await begin()
            }
            let adjustment = i % 3
            var expected = base
            if adjustment >= 1 { expected = await write(id, 0.35) }
            if adjustment == 2 { expected = await write(id, 1) }
            // Next-take choice changes while the boost still belongs to this route.
            InputSelection.current = "org.lighttts.ci.signal.2"
            app.cancel()
            require(!app.recordingPanelVisible && app.state == "idle")
            await app.testRestoration()
            try! await Task.sleep(nanoseconds: 160_000_000)
            let final = read(id)
            record(
                "actual", [i, Int(expected * 10000), Int(final * 10000), final == expected ? 1 : 0])
            require(app.history.count == history && NSPasteboard.general.changeCount == clipboard)
            if final != expected { failures += 1 }
        }
        await SignalExercise.wait { witness.finished == 18 }
        record("silent", [witness.finished])
        _ = await write(id, original)
        record("levels", [36, failures])
        exit(failures == 0 ? 0 : 1)
    }
}

/// Cancel can leave the previous drain in flight while the next microphone
/// starts. Attribute samples to the device that opened, even if replies cross.
final class LevelWitness: @unchecked Sendable {
    static let shared = LevelWitness()
    private let lock = NSLock()
    private var reported: AudioObjectID?
    private var pending = Set<ObjectIdentifier>()
    private var completed = 0
    var device: AudioObjectID? { lock.withLock { reported } }
    var finished: Int { lock.withLock { completed } }

    func arm() { lock.withLock { reported = nil } }
    func opened(_ source: HALInput) {
        let device = source.device
        precondition(source.format.sampleRate == 32000 && source.format.channelCount == 1)
        lock.withLock {
            precondition(device != nil && reported == nil)
            precondition(pending.insert(ObjectIdentifier(source)).inserted)
            reported = device
        }
    }
    func drained(_ audio: PCM16k, source: HALInput, frames: Int, gap: Bool) {
        precondition(!gap && frames > 0 && !audio.isEmpty && abs(audio.count - frames / 2) <= 1)
        precondition(audio.withSamples { $0.allSatisfy { $0 == 0 } })
        lock.withLock {
            precondition(pending.remove(ObjectIdentifier(source)) != nil)
            completed += 1
        }
    }
}
