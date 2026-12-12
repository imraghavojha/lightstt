import AVFoundation
import AudioToolbox
import CoreAudio
import LightTTSCore
import LightTTSRuntime
import Combine

enum InputSelection {
    static let key = "inputDeviceUID"
    static var current: String {
        get { SettingsDefaults.store.string(forKey: key) ?? "" }
        set { SettingsDefaults.store.set(newValue, forKey: key) }
    }
}

struct InputDevice: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    /// Physical and user-facing virtual inputs, without the private aggregate devices
    /// Core Audio creates for voice processing or default-device routing.
    static var available: [InputDevice] {
        var seen = Set<String>()
        return AudioSettings.deviceIDs.compactMap { device in
            guard isInput(device), isAlive(device),
                  let input = describe(device), seen.insert(input.id).inserted else { return nil }
            return input
        }
    }

    private static func isInput(_ device: AudioDeviceID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreams, mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain)
        var bytes: UInt32 = 0
        return AudioObjectGetPropertyDataSize(device, &address, 0, nil, &bytes) == noErr
            && bytes >= MemoryLayout<AudioStreamID>.stride
    }

    private static func isAlive(_ device: AudioDeviceID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceIsAlive, mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var alive: UInt32 = 0
        var bytes = UInt32(MemoryLayout.size(ofValue: alive))
        return AudioObjectGetPropertyData(device, &address, 0, nil, &bytes, &alive) == noErr
            && alive != 0
    }

    private static func describe(_ device: AudioDeviceID) -> InputDevice? {
        guard device != kAudioObjectUnknown, let uid = uid(of: device), !uid.isEmpty else { return nil }
        let label = name(of: device)
        guard !isHiddenSystemDevice(uid: uid, name: label) else { return nil }
        return InputDevice(id: uid, name: label)
    }
    static func isHiddenSystemDevice(uid: String, name: String) -> Bool {
        let prefixes = ["CADefaultDeviceAggregate", "VPAUAggregateAudioDevice", "CAVoiceProcessing"]
        return prefixes.contains { uid.hasPrefix($0) || name.hasPrefix($0) }
    }
    /// The current system default input, used to label the "follow default" choice.
    static var systemDefault: InputDevice? {
        guard let id = AudioSettings.device(for: "", scope: kAudioDevicePropertyScopeInput),
              isInput(id), isAlive(id) else { return nil }
        return describe(id)
    }
    /// One entry per microphone: the system default appears once, as the "follow default"
    /// choice (empty ID), followed by every other input.
    static func choices(available: [InputDevice], systemDefault: InputDevice?) -> [InputDevice] {
        let followDefault = InputDevice(id: "", name: systemDefault?.name ?? "System Default")
        return [followDefault] + available.filter { $0.id != systemDefault?.id }
    }
    static func options(available: [InputDevice], systemDefault: InputDevice?, selected: String) -> [InputDevice] {
        var seen = Set<String>()
        var available = available.filter { !$0.id.isEmpty && seen.insert($0.id).inserted }
        if let systemDefault, !seen.contains(systemDefault.id) { available.append(systemDefault) }
        // Number homonyms by stable local UID order, independent of discovery and default order.
        let names = Dictionary(grouping: available, by: \.name)
        func label(_ device: InputDevice) -> InputDevice {
            guard let group = names[device.name], group.count > 1,
                let index = group.map(\.id).sorted().firstIndex(of: device.id) else { return device }
            return InputDevice(id: device.id, name: device.name + " (" + String(index + 1) + ")")
        }
        let systemDefault = systemDefault.map(label)
        var result = choices(available: available.map(label), systemDefault: systemDefault)
        if let systemDefault {
            result[0] = InputDevice(id: "", name: "System Default · " + systemDefault.name)
            result.insert(InputDevice(id: systemDefault.id, name: "Pin " + systemDefault.name), at: 1)
        }
        if !selected.isEmpty && !result.contains(where: { $0.id == selected }) {
            result.append(InputDevice(id: selected, name: "Unavailable microphone"))
        }
        return result
    }

    static func applySelection(to engine: AVAudioEngine, deviceUID: String) throws -> RouteIdentity {
        guard var device = AudioSettings.device(for: deviceUID, scope: kAudioDevicePropertyScopeInput),
              let route = RouteIdentity(selection: deviceUID, device: device, uid: uid(of: device)),
              isInput(device), isAlive(device), let unit = engine.inputNode.audioUnit
        else { throw SpeechError.audio("The selected microphone is unavailable.") }
        // Set this input unit only. Never change the system-wide default or silently
        // substitute another microphone for an unavailable pin.
        if route.followsDefault && matches(engine, expected: route) { return route }
        let status = AudioUnitSetProperty(unit, kAudioOutputUnitProperty_CurrentDevice,
                                          kAudioUnitScope_Global, 0, &device,
                                          UInt32(MemoryLayout<AudioDeviceID>.size))
        guard status == noErr, matches(engine, expected: route) else {
            throw SpeechError.audio("Could not select the microphone.")
        }
        return route
    }

    static func matches(_ engine: AVAudioEngine, expected: RouteIdentity) -> Bool {
        guard let unit = engine.inputNode.audioUnit else { return false }
        var device: AudioDeviceID = 0
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioUnitGetProperty(unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global,
                                   0, &device, &size) == noErr, device == expected.device else { return false }
        let current = expected.followsDefault
            ? AudioSettings.device(for: "", scope: kAudioDevicePropertyScopeInput) : nil
        return expected.matches(active: device, uid: uid(of: device), alive: isAlive(device),
                                hasInput: isInput(device), systemDefault: current)
    }

    static func name(of device: AudioDeviceID) -> String {
        stringProperty(device, kAudioObjectPropertyName) ?? "Microphone"
    }
    static func uid(of device: AudioDeviceID) -> String? {
        stringProperty(device, kAudioDevicePropertyDeviceUID)
    }
    private static func stringProperty(_ device: AudioDeviceID, _ selector: AudioObjectPropertySelector) -> String? {
        var address = AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var value: CFString = "" as CFString
        var size = UInt32(MemoryLayout<CFString>.size)
        let status = withUnsafeMutablePointer(to: &value) {
            AudioObjectGetPropertyData(device, &address, 0, nil, &size, $0)
        }
        return status == noErr ? value as String : nil
    }
}

@MainActor final class InputCatalogue: ObservableObject {
    static let shared = InputCatalogue()
    @Published private var available: [InputDevice] = []
    @Published private var systemDefault: InputDevice?
    private var refreshing = false
    private var pending = false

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
        guard !refreshing else { pending = true; return }
        refreshing = true
        Task {
            repeat {
                pending = false
                let result = await Task.detached(priority: .utility) {
                    (InputDevice.available, InputDevice.systemDefault)
                }.value
                guard !pending else { continue }
                if available != result.0 { available = result.0 }
                if systemDefault != result.1 { systemDefault = result.1 }
            } while pending
            refreshing = false
        }
    }
}
