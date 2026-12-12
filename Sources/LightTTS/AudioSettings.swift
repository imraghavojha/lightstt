import AppKit
import CoreAudio
import AudioToolbox
import LightTTSRuntime

final class AudioSettings: @unchecked Sendable {
    private let gate = MediaGate()
    private let sessionQueue = DispatchQueue(label: "com.lighttts.audio-session")
    private var volumeSession: SystemVolume?
    private var boosted: SystemVolume?
    private let pauseSession: MediaPauseSession
    init(media: (any MediaControlling)? = nil) {
        pauseSession = MediaPauseSession(controller: (ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] ?? "").isEmpty ? (media ?? SystemMediaController(gate: gate)) : NoopMediaController())
    }


    static func device(for uid: String, scope: AudioObjectPropertyScope) -> AudioDeviceID? {
        if uid.isEmpty { return defaultDevice(scope: scope) }
        return deviceIDs.first { InputDevice.uid(of: $0) == uid }
    }
    static var deviceIDs: [AudioDeviceID] {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size) == noErr else { return [] }
        var devices = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &devices) == noErr else { return [] }
        return Array(devices.prefix(Int(size) / MemoryLayout<AudioDeviceID>.size))
    }
    private static func defaultDevice(scope: AudioObjectPropertyScope) -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(mSelector: scope == kAudioDevicePropertyScopeInput ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var device: AudioDeviceID = 0; var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        return AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr ? device : nil
    }
    func begin(completion: @escaping @Sendable (String?) -> Void) {
        begin(options: nil, completion: completion)
    }
    func begin(options: DuckingOptions?, completion: @escaping @Sendable (String?) -> Void) {
        let token = gate.start()
        sessionQueue.async { [self] in
            guard gate.isCurrent(token) else { return }
            gate.setOperation(token)
            let warning = beginSession(options: options)
            if !gate.isCurrent(token) { endSession() } else { completion(warning) }
        }
    }
    private func beginSession(options: DuckingOptions?) -> String? {
        let defaults = UserDefaults.standard
        let testAudio = !(ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] ?? "").isEmpty
        if !testAudio, options?.increaseMicrophoneVolume ?? defaults.bool(forKey: "increaseMicVolume"),
            let input = options?.inputDevice ?? Self.device(for: defaults.string(forKey: InputSelection.key) ?? "", scope: kAudioDevicePropertyScopeInput),
            let session = SystemVolume(object: input, scope: kAudioDevicePropertyScopeInput, queue: sessionQueue),
            gate.operationIsActive()
        {
            boosted = session
            _ = session.start(factor: nil)
        }
        let mode: String
        switch options?.mode {
        case .pause: mode = "Pause"
        case .mute: mode = "Mute"
        case .lower: mode = "Lower"
        case .none?: mode = "None"
        case nil: mode = defaults.string(forKey: "recordingSound") ?? "Pause"
        }
        if mode == "Pause" {
            Diagnostics.shared.record(.pauseRequested)
            do { try pauseSession.begin() }
            catch {
                Diagnostics.shared.record(.pauseUnconfirmed)
                let muted = !testAudio && applyOutputVolume(factor: 0)
                return muted ? "Pause unconfirmed. Output muted for this recording." : "Could not verify pause or mute. Check Automation permission."
            }
        }
        if ["Mute", "Lower"].contains(mode), !testAudio, !applyOutputVolume(factor: mode == "Mute" ? 0 : 0.3) {
            return "Could not verify output volume."
        }
        return nil
    }
    private func applyOutputVolume(factor: Float) -> Bool {
        guard gate.operationIsActive(), let device = Self.defaultDevice(scope: kAudioDevicePropertyScopeOutput) else { return false }
        guard let session = SystemVolume(object: device, scope: kAudioDevicePropertyScopeOutput, queue: sessionQueue) else { return false }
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
