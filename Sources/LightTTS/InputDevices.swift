import AVFoundation
import AudioToolbox
import CoreAudio
import LightTTSCore
import LightTTSRuntime
import Combine

struct InputDevice: Identifiable, Equatable {
    let id: String
    let name: String
    /// Physical and user-facing virtual inputs, without the private aggregate devices
    /// Core Audio creates for voice processing or default-device routing.
    static var available: [InputDevice] {
        var seen = Set<String>()
        return AVCaptureDevice.DiscoverySession(deviceTypes: [.microphone, .external], mediaType: .audio, position: .unspecified).devices.compactMap { device in
            guard !isHiddenSystemDevice(uid: device.uniqueID, name: device.localizedName), seen.insert(device.uniqueID).inserted else { return nil }
            return InputDevice(id: device.uniqueID, name: device.localizedName)
        }
    }
    static func isHiddenSystemDevice(uid: String, name: String) -> Bool {
        let prefixes = ["CADefaultDeviceAggregate", "VPAUAggregateAudioDevice", "CAVoiceProcessing"]
        return prefixes.contains { uid.hasPrefix($0) || name.hasPrefix($0) }
    }
    /// The current system default input, used to label the "follow default" choice.
    static var systemDefault: InputDevice? {
        guard let device = AVCaptureDevice.default(for: .audio), !isHiddenSystemDevice(uid: device.uniqueID, name: device.localizedName) else { return nil }
        return InputDevice(id: device.uniqueID, name: device.localizedName)
    }
    /// One entry per microphone: the system default appears once, as the "follow default"
    /// choice (empty ID), followed by every other input.
    static func choices(available: [InputDevice], systemDefault: InputDevice?) -> [InputDevice] {
        let followDefault = InputDevice(id: "", name: systemDefault?.name ?? "System Default")
        return [followDefault] + available.filter { $0.id != systemDefault?.id }
    }
    static func options(available: [InputDevice], systemDefault: InputDevice?, selected: String) -> [InputDevice] {
        var result = choices(available: available, systemDefault: systemDefault)
        if let systemDefault {
            result[0] = InputDevice(id: "", name: "System Default · " + systemDefault.name)
            result.insert(InputDevice(id: systemDefault.id, name: "Pin " + systemDefault.name), at: 1)
        }
        if !selected.isEmpty && !result.contains(where: { $0.id == selected }) {
            result.append(InputDevice(id: selected, name: "Unavailable microphone"))
        }
        return result
    }

    static func applySelection(to engine: AVAudioEngine, deviceUID: String) throws -> AudioDeviceID {
        guard var device = AudioSettings.device(for: deviceUID, scope: kAudioDevicePropertyScopeInput),
            device != kAudioObjectUnknown, let unit = engine.inputNode.audioUnit
        else { throw SpeechError.audio("The selected microphone is unavailable.") }
        if !deviceUID.isEmpty {
            let status = AudioUnitSetProperty(unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0, &device, UInt32(MemoryLayout<AudioDeviceID>.size))
            guard status == noErr else { throw SpeechError.audio("Could not select the microphone.") }
        }
        return device
    }

    static func matches(_ engine: AVAudioEngine, expected: AudioDeviceID) -> Bool {
        guard let unit = engine.inputNode.audioUnit else { return false }
        var device: AudioDeviceID = 0
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioUnitGetProperty(unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0, &device, &size)
        return status == noErr && InputHealth.verified(expected: expected, actual: device)
    }

    static func name(of device: AudioDeviceID) -> String {
        var address = AudioObjectPropertyAddress(mSelector: kAudioObjectPropertyName, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var value: CFString = "" as CFString
        var size = UInt32(MemoryLayout<CFString>.size)
        let status = withUnsafeMutablePointer(to: &value) {
            AudioObjectGetPropertyData(device, &address, 0, nil, &size, $0)
        }
        return status == noErr ? value as String : "Microphone"
    }
}

@MainActor final class InputCatalogue: ObservableObject {
    static let shared = InputCatalogue()
    @Published private var available: [InputDevice] = []
    @Published private var systemDefault: InputDevice?
    private var request = 0

    private init() {
        for selector in [kAudioHardwarePropertyDefaultInputDevice, kAudioHardwarePropertyDevices] {
            var address = AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main) { [weak self] _, _ in
                Task { @MainActor in self?.refresh() }
            }
        }
        refresh()
    }

    func choices(for selected: String) -> [InputDevice] {
        InputDevice.options(available: available, systemDefault: systemDefault, selected: selected)
    }

    func refresh() {
        request += 1
        let token = request
        Task {
            let result = await Task.detached(priority: .utility) {
                (InputDevice.available, InputDevice.systemDefault)
            }.value
            guard token == request else { return }
            available = result.0
            systemDefault = result.1
        }
    }
}
