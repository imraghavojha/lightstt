import AVFoundation
import AppKit
import AudioToolbox
import CoreAudio

/// Release measurement fixture. The parent samples this process externally.
/// No signal contents leave the app and there is no helper or history write.
enum InputCost {
    private static let stopped = AsyncStream<Int>.makeStream(bufferingPolicy: .bufferingNewest(1))
    static func event(_ stage: Int, _ frames: Int = 0) {
        print("LAB live", stage, frames)
        fflush(stdout)
        if stage == 5 { stopped.continuation.yield(frames) }
    }

    // Only an exact direct device match, or the sole active input of
    // AVAudioEngine's implicit default aggregate, can identify a route.
    static func inputs(_ device: AudioDeviceID) -> [AudioDeviceID] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioAggregateDevicePropertyActiveSubDeviceList,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(device, &address, 0, nil, &size) == noErr, size > 0,
            size % 4 == 0
        else { return [] }
        var ids = [AudioDeviceID](repeating: 0, count: Int(size) / 4)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &ids) == noErr else {
            return []
        }
        return ids.filter { id in
            var streams = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyStreams,
                mScope: kAudioDevicePropertyScopeInput, mElement: kAudioObjectPropertyElementMain)
            var bytes: UInt32 = 0
            precondition(AudioObjectGetPropertyDataSize(id, &streams, 0, nil, &bytes) == noErr)
            return bytes > 0
        }
    }

    static let index = Int(ProcessInfo.processInfo.environment["PIN_SIGNAL"]!)!
    static var selected: String { "org.lighttts.ci.signal.\(index)" }
    static func format(_ format: AVAudioFormat) {
        print("LAB format", [Int(format.sampleRate), Int(format.channelCount)])
        fflush(stdout)
    }
    static func check(_ data: UnsafeBufferPointer<Float>, raw: Int, calls: Int, errors: Int) {
        let evidence = Signature.measure(data, expected: index, frames: raw)
        print("LAB integrity", evidence + [calls, errors])
        fflush(stdout)
    }

    static func checkDevice(_ device: AudioDeviceID?) {
        guard let device, device != kAudioObjectUnknown,
            AudioSettings.device(for: selected, scope: kAudioDevicePropertyScopeInput) == device
        else { exit(4) }
        event(2)
    }

    static func verify(_ unit: AudioUnit?) {
        var device = AudioDeviceID(0)
        var bytes: UInt32 = 4
        guard let unit,
            AudioUnitGetProperty(
                unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global,
                0, &device, &bytes) == noErr
        else { exit(3) }
        if let expected = AudioSettings.device(for: "", scope: kAudioDevicePropertyScopeInput),
            expected != device,
            UserDefaults.standard.string(forKey: "inputDeviceUID")?.isEmpty != false,
            inputs(device) == [expected]
        {
            event(2, 1)
            return
        }
        checkDevice(device)
    }

    @MainActor static func run(_ app: AppController) async {
        let env = ProcessInfo.processInfo.environment
        precondition(env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["VIRTUAL_RUNNER"] == "yes")
        precondition(env["LIGHTTTS_TEST_AUDIO"] == nil && env["LIGHTTTS_TEST_WAV"] == nil)
        precondition(env["LIGHTTTS_TEST_MODEL"] == "uninstalled")
        let defaults = UserDefaults.standard
        precondition(defaults.string(forKey: "soundEffects") == "Off")
        precondition(defaults.string(forKey: "recordingSound") == "None")
        precondition(!defaults.bool(forKey: "increaseMicVolume"))
        precondition((defaults.string(forKey: "inputDeviceUID") ?? "").isEmpty)
        precondition(AVCaptureDevice.authorizationStatus(for: .audio) == .authorized)
        if env["PIN_INPUT"] == "yes" {
            let pin = selected
            precondition((0..<5).contains(index))
            precondition(
                AudioSettings.device(for: pin, scope: kAudioDevicePropertyScopeInput) != nil)
            var arguments = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
            arguments["inputDeviceUID"] = pin
            defaults.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
            precondition(defaults.string(forKey: "inputDeviceUID") == pin)
        }
        let history = app.history.count
        let clipboard = NSPasteboard.general.changeCount
        try! await Task.sleep(nanoseconds: 2_000_000_000)
        event(1)
        app.start()
        for _ in 0..<400 {
            if app.state == "recording" { break }
            try! await Task.sleep(nanoseconds: 10_000_000)
        }
        precondition(app.state == "recording" && app.recordingPanelVisible)
        event(3)
        // A sleeping background accessory can have its timer coalesced.
        // Keep its scheduler policy untouched and stop from the external clock.
        await withCheckedContinuation { (resume: CheckedContinuation<Void, Never>) in
            DispatchQueue.global(qos: .userInitiated).async {
                precondition(FileHandle.standardInput.readData(ofLength: 1) == Data([84]))
                resume.resume()
            }
        }
        event(4)
        precondition(app.state == "recording" && app.recordingPanelVisible)
        app.cancel()
        precondition(app.state == "idle")
        var finished = stopped.stream.makeAsyncIterator()
        let received = await finished.next()
        precondition((received ?? 0) > 0)
        event(6)
        try! await Task.sleep(nanoseconds: 4_000_000_000)
        precondition(app.state == "idle" && !app.recordingPanelVisible)
        precondition(app.history.count == history && NSPasteboard.general.changeCount == clipboard)
        event(7)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
