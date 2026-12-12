import CoreAudio
import Foundation
import LightTTSRuntime

/// Subscribe before enumerating inputs. A headset can keep the very same
/// device ID and UID while changing from output-only to a usable microphone.
/// No polling or synchronous property reads on the UI thread.
actor InputInventoryReader {
    private final class Observation {
        private let device: AudioObjectID
        private let listener: AudioObjectPropertyListenerBlock
        private var registrations: [AudioObjectPropertyAddress] = []
        private(set) var failed = false

        init(_ device: AudioObjectID, changes: @escaping @Sendable () -> Void) {
            self.device = device
            listener = { _, _ in changes() }
            if device == AudioObjectID(kAudioObjectSystemObject) {
                listen(kAudioHardwarePropertyDevices)
                listen(kAudioHardwarePropertyDefaultInputDevice)
            } else {
                listen(kAudioObjectPropertyName)
                listen(kAudioDevicePropertyDeviceIsAlive)
                listen(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeWildcard)
            }
        }

        private func listen(
            _ selector: AudioObjectPropertySelector,
            scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
        ) {
            var address = AudioObjectPropertyAddress(
                mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
            if AudioObjectAddPropertyListenerBlock(device, &address, .main, listener) == noErr {
                registrations.append(address)
            } else {
                failed = true
                Diagnostics.shared.record(.routeWatchUnavailable)
            }
        }

        deinit {
            for var address in registrations {
                AudioObjectRemovePropertyListenerBlock(device, &address, .main, listener)
            }
        }
    }

    private let changes: @Sendable () -> Void
    private var system: Observation?
    private var devices: [AudioObjectID: Observation] = [:]

    init(changes: @escaping @Sendable () -> Void) {
        self.changes = changes
    }

    func read() -> (inventory: InputInventory?, unobserved: Bool) {
        let host = AudioObjectID(kAudioObjectSystemObject)
        if system == nil || system?.failed == true { system = Observation(host, changes: changes) }
        guard let ids = AudioSettings.enumerateDevices() else { return (nil, true) }
        let current = Set(ids)
        for id in devices.keys where !current.contains(id) { devices[id] = nil }
        var missing = system?.failed == true
        for id in ids {
            if devices[id] == nil || devices[id]?.failed == true {
                devices[id] = Observation(id, changes: changes)
            }
            if devices[id]?.failed == true { missing = true }
        }
        return (
            InputInventory(
                available: InputDevice.inputs(among: ids), systemDefault: InputDevice.systemDefault),
            missing
        )
    }
}
