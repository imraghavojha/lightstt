import CoreAudio
import Foundation
import LightTTSRuntime

/// A device number can be recycled after unplug. Re-read the UID on both
/// readback and restoration, including the optional microphone boost.
private struct DeviceVolume: OutputVolumeControlling {
    let object: AudioDeviceID
    let scope: AudioObjectPropertyScope
    private let uid: String

    init?(_ object: AudioDeviceID, scope: AudioObjectPropertyScope) {
        guard object != kAudioObjectUnknown, let identity = InputDevice.uid(of: object),
            !identity.isEmpty
        else { return nil }
        self.object = object
        self.scope = scope
        self.uid = identity
    }

    private var attached: Bool { InputDevice.uid(of: object) == uid }

    func address(_ channel: UInt32) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar, mScope: scope, mElement: channel)
    }

    func read(_ channel: UInt32) -> Float? {
        var property = address(channel)
        var writable: DarwinBoolean = false
        guard attached, AudioObjectHasProperty(object, &property),
            AudioObjectIsPropertySettable(object, &property, &writable) == noErr,
            writable.boolValue
        else { return nil }
        var value: Float = 0
        var size = UInt32(MemoryLayout.size(ofValue: value))
        guard AudioObjectGetPropertyData(object, &property, 0, nil, &size, &value) == noErr
        else { return nil }
        return value
    }

    func volumes() -> [(UInt32, Float)] {
        if let master = read(0) { return [(0, master)] }
        return [UInt32(1), 2].compactMap { channel in read(channel).map { (channel, $0) } }
    }

    func setVolume(_ value: Float, channel: UInt32) -> Bool {
        guard attached else { return false }
        var property = address(channel)
        var target = value
        return AudioObjectSetPropertyData(
            object, &property, 0, nil, UInt32(MemoryLayout<Float>.size), &target) == noErr
    }
}

/// Serialized on AudioSettings.sessionQueue, including all property callbacks.
final class SystemVolume {
    private let queue: DispatchQueue
    private let device: DeviceVolume
    private let session: OutputVolumeSession
    private var observers: [(AudioObjectPropertyAddress, AudioObjectPropertyListenerBlock)] = []

    init?(object: AudioDeviceID, scope: AudioObjectPropertyScope, queue: DispatchQueue) {
        guard let volume = DeviceVolume(object, scope: scope) else { return nil }
        device = volume
        self.queue = queue
        session = OutputVolumeSession(controller: volume) { Thread.sleep(forTimeInterval: 0.02) }
    }

    func start(factor: Float?) -> Bool {
        let confirmed = factor.map { session.begin(factor: $0) } ?? session.boost()
        for channel in session.channels {
            var property = device.address(channel)
            let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                guard let self else { return }
                self.session.observe(channel, value: self.device.read(channel))
            }
            if AudioObjectAddPropertyListenerBlock(device.object, &property, queue, listener)
                == noErr
            {
                observers.append((property, listener))
            } else {
                Diagnostics.shared.record(.volumeWatchUnavailable)
            }
        }
        Diagnostics.shared.record(confirmed ? .volumeChanged : .volumeUnconfirmed)
        return confirmed
    }

    private func detach() {
        for (address, listener) in observers {
            var property = address
            AudioObjectRemovePropertyListenerBlock(device.object, &property, queue, listener)
        }
        observers.removeAll()
    }

    func restore() {
        detach()
        switch session.end() {
        case .restored: Diagnostics.shared.record(.volumeRestored)
        case .userAdjusted: Diagnostics.shared.record(.volumeAdjusted)
        case .unconfirmed: Diagnostics.shared.record(.volumeUnconfirmed)
        case .unchanged: break
        }
    }

    deinit { detach() }
}
