import AppKit
import CoreAudio
import AudioToolbox
import LightTTSRuntime

final class AudioSettings: @unchecked Sendable {
    private let gate = MediaGate()
    private let log: Diagnostics
    private let trace: PlaybackTrace
    private let sessionQueue = DispatchQueue(label: "com.lighttts.audio-session")
    private var volumeSession: SystemVolume?
    private var boosted: SystemVolume?
    private let pauseSession: MediaPauseSession
    private let systemAudio: Bool

    init(log: Diagnostics = .shared, media: ((MediaGate) -> any MediaControlling)? = nil) {
        self.log = log
        trace = PlaybackTrace(log: log)
        // A supplied transport shares the production ordering and cancellation gate.
        // It must never fall through to the system mixer on failure.
        systemAudio = media == nil && (ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] ?? "").isEmpty
        if let media {
            pauseSession = MediaPauseSession(controller: media(gate))
        } else if systemAudio {
            pauseSession = MediaPauseSession(controller: SystemMediaController(gate: gate, trace: trace))
        } else {
            pauseSession = MediaPauseSession(controller: NoopMediaController())
        }
    }


    static func device(for uid: String, scope: AudioObjectPropertyScope) -> AudioDeviceID? {
        if uid.isEmpty { return defaultDevice(scope: scope) }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyTranslateUIDToDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        let key = uid as CFString
        var device = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout.size(ofValue: device))
        let status = withUnsafePointer(to: key) {
            AudioObjectGetPropertyData(
                AudioObjectID(kAudioObjectSystemObject), &address, UInt32(MemoryLayout<CFString>.size),
                $0, &size, &device)
        }
        if status == noErr, device != kAudioObjectUnknown, InputDevice.uid(of: device) == uid { return device }
        // Some private aggregates are visible only in the caller's device list.
        return enumerateDevices()?.first { InputDevice.uid(of: $0) == uid }
    }

    static func enumerateDevices() -> [AudioDeviceID]? {
        let system = AudioObjectID(kAudioObjectSystemObject)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        let stride = UInt32(MemoryLayout<AudioDeviceID>.stride)
        // A hotplug can resize the list between these two HAL calls. Preserve
        // the last published inventory if neither read returns a complete list.
        for _ in 0..<2 {
            var size: UInt32 = 0
            guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr,
                  size.isMultiple(of: stride) else { continue }
            if size == 0 { return [] }
            var ids = [AudioDeviceID](repeating: 0, count: Int(size / stride))
            guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr,
                  size.isMultiple(of: stride), size / stride <= ids.count else { continue }
            ids.removeLast(ids.count - Int(size / stride))
            return ids
        }
        return nil
    }

    private static func defaultDevice(scope: AudioObjectPropertyScope) -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(mSelector: scope == kAudioDevicePropertyScopeInput ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var device: AudioDeviceID = 0; var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        return AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr ? device : nil
    }
    func begin(options: DuckingOptions, completion: @escaping @Sendable (String?) -> Void) {
        let token = gate.start()
        let attempt = log.currentAttempt()
        sessionQueue.async { [self] in
            guard gate.isCurrent(token) else { return }
            gate.setOperation(token)
            trace.begin(attempt)
            let warning = beginSession(options: options)
            if !gate.isCurrent(token) { endSession() } else { completion(warning) }
        }
    }
    private func beginSession(options: DuckingOptions) -> String? {
        if systemAudio, options.increaseMicrophoneVolume, let input = options.input,
            gate.operationIsActive()
        {
            // The session queue can be held up by a previous player reply.
            // Never resolve an old device number or the next take's preference here.
            if let session = SystemVolume(input: input, queue: sessionQueue, trace: trace), gate.operationIsActive() {
                boosted = session
                _ = session.start(factor: nil)
            } else {
                trace.record(.volumeUnconfirmed)
            }
        }
        switch options.mode {
        case .pause:
            trace.record(.pauseRequested)
            do { try pauseSession.begin() }
            catch {
                trace.record(.pauseUnconfirmed)
                let muted = systemAudio && applyOutputVolume(factor: 0)
                return muted ? "Pause unconfirmed. Default output muted for this recording." : "Could not verify pause or mute. Check Automation permission."
            }
        case .mute, .lower:
            if systemAudio, !applyOutputVolume(factor: options.mode == .mute ? 0 : 0.3) {
                return "Could not verify output volume."
            }
        case .none: break
        }
        return nil
    }
    private func applyOutputVolume(factor: Float) -> Bool {
        guard gate.operationIsActive(), let device = Self.defaultDevice(scope: kAudioDevicePropertyScopeOutput) else { return false }
        guard let session = SystemVolume(output: device, queue: sessionQueue, trace: trace) else { return false }
        volumeSession = session
        return session.start(factor: factor)
    }
    func end() {
        let token = gate.stop()
        sessionQueue.async { [self] in gate.setOperation(token); endSession() }
    }
    private func endSession() {
        volumeSession?.restore()
        volumeSession = nil
        boosted?.restore()
        boosted = nil
        pauseSession.end()
    }
    func waitForRestoration() async {
        await withCheckedContinuation { continuation in sessionQueue.async { continuation.resume() } }
    }
    static func cue(start: Bool) {
        guard (ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] ?? "").isEmpty else { return }
        let defaults = UserDefaults.standard
        let style = defaults.string(forKey: "soundEffects") ?? "Classic"
        guard style != "Off", let sound = NSSound(named: NSSound.Name(style == "Simple" ? "Tink" : (start ? "Glass" : "Pop"))) else { return }
        sound.volume = Float(defaults.object(forKey: "soundVolume") as? Double ?? 0.8); sound.play()
    }
}
