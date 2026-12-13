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

    private static let voice = ProcessInfo.processInfo.environment["SUSTAINED_PCM"]
    private static let fixture = "org.lighttts.ci.signal.5"
    private static var requested: AudioDeviceID? {
        AudioSettings.device(
            for: voice == nil ? "" : fixture, scope: kAudioDevicePropertyScopeInput)
    }

    /// Invoked after the active window. Check every non-padding sample in
    /// order with a byte match, including digital silence inside the sentence.
    /// The host never receives the capture, only length and comparison flags.
    static func proof(_ input: UnsafeBufferPointer<Float>) {
        guard let voice else { return }
        let reference = try! Data(contentsOf: URL(fileURLWithPath: voice), options: .mappedIfSafe)
        let result = reference.withUnsafeBytes { bytes -> [Int] in
            let words = bytes.bindMemory(to: Float.self)
            guard words.count > 800000, let x = input.firstIndex(where: { $0 != 0 }),
                let y = words.firstIndex(where: { $0 != 0 }), x >= y
            else { return [input.count, words.count, 0, 0, 0] }
            let lead = x - y
            let end = lead + words.count
            guard end <= input.count else { return [input.count, words.count, lead, 0, 0] }
            let exact =
                memcmp(input.baseAddress! + lead, bytes.baseAddress!, bytes.count) == 0
                && input[end...].allSatisfy { $0 == 0 }
            return [input.count, words.count, lead, input.count - end, exact ? 1 : 0]
        }
        print("LAB sustained", result)
        fflush(stdout)
    }

    static func checkDevice(_ device: AudioDeviceID?) {
        guard let device, device != kAudioObjectUnknown,
            requested == device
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
            let selected: String? = voice == nil ? InputDevice.systemDefault?.id : fixture
            guard let pin = selected, !pin.isEmpty, let requested,
                AudioSettings.device(for: pin, scope: kAudioDevicePropertyScopeInput) == requested
            else { exit(5) }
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
