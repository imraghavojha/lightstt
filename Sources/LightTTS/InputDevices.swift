import Foundation
import CoreAudio
import LightTTSCore
import LightTTSRuntime
import Combine

enum InputSelection {
    static let key = "inputDeviceUID"
    static var current: String {
        get { SettingsDefaults.store.string(forKey: key) ?? "" }
        set {
            if current != newValue { Diagnostics.shared.record(.inputChanged) }
            SettingsDefaults.store.set(newValue, forKey: key)
        }
    }
}

typealias InputDevice = InputDeviceDescriptor

extension InputDeviceDescriptor {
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
        InputInventory(available: available, systemDefault: systemDefault).choices(for: selected)
    }

    static func resolve(_ deviceUID: String) throws -> RouteIdentity {
        guard let device = AudioSettings.device(for: deviceUID, scope: kAudioDevicePropertyScopeInput),
              let route = RouteIdentity(selection: deviceUID, device: device, uid: uid(of: device)),
              isInput(device), isAlive(device)
        else { throw SpeechError.audio("The selected microphone is unavailable.") }
        return route
    }

    static func matches(_ active: AudioDeviceID?, expected: RouteIdentity) -> Bool {
        guard let device = active, device == expected.device else { return false }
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
    @Published private(set) var inventory = InputInventory(available: [], systemDefault: nil)
    private var unobserved = false
    private var refreshing = false
    private var pending = false

    private init() {
        for selector in [kAudioHardwarePropertyDefaultInputDevice, kAudioHardwarePropertyDevices] {
            var address = AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            let status = AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main) { [weak self] _, _ in
                Task { @MainActor in self?.refresh() }
            }
            if status != noErr {
                unobserved = true
                Diagnostics.shared.record(.routeWatchUnavailable)
            }
        }
        refresh()
    }

    func choices(for selected: String) -> [InputDevice] {
        inventory.choices(for: selected)
    }

    func presented() {
        if unobserved { refresh() }
    }

    func refresh() {
        guard !refreshing else { pending = true; return }
        refreshing = true
        Task {
            repeat {
                pending = false
                let result = await Task.detached(priority: .utility) {
                    InputInventory(available: InputDevice.available, systemDefault: InputDevice.systemDefault)
                }.value
                guard !pending else { continue }
                if inventory != result { inventory = result }
            } while pending
            refreshing = false
        }
    }
}
