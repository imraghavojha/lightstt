import CoreAudio
import Foundation
import LightTTSRuntime
import LightTTSHAL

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

    var attached: Bool { InputDevice.uid(of: object) == uid }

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
        guard AudioObjectGetPropertyData(object, &property, 0, nil, &size, &value) == noErr,
            size == MemoryLayout<Float>.size, value.isFinite, (0...1).contains(value)
        else { return nil }
        return value
    }

    func volumes() -> [(UInt32, Float)] {
        VolumeLayout.snapshot(read: read, channelCount: channelCount)
    }

    // Scope matters on duplex devices. Check both the byte count and the
    // variable-length list before traversing HAL-owned layout information.
    func channelCount() -> UInt32? {
        var property = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration, mScope: scope,
            mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        let stride = MemoryLayout<AudioBuffer>.stride
        guard attached, let offset = MemoryLayout<AudioBufferList>.offset(of: \.mBuffers),
            AudioObjectGetPropertyDataSize(object, &property, 0, nil, &size) == noErr,
            Int(size) >= offset + stride,
            Int(size) <= offset + Int(VolumeLayout.maximumChannels) * stride
        else { return nil }

        let capacity = Int(size)
        let raw = UnsafeMutableRawPointer.allocate(
            byteCount: capacity, alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { raw.deallocate() }
        guard AudioObjectGetPropertyData(object, &property, 0, nil, &size, raw) == noErr,
            Int(size) == capacity, attached
        else { return nil }
        let buffers = Int(raw.load(as: UInt32.self))
        guard buffers > 0, buffers <= (capacity - offset) / stride else { return nil }
        var total: UInt32 = 0
        for index in 0..<buffers {
            let n = raw.load(fromByteOffset: offset + index * stride, as: AudioBuffer.self)
                .mNumberChannels
            guard n <= VolumeLayout.maximumChannels - total else { return nil }
            total += n
        }
        return total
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
    private let trace: PlaybackTrace
    private var observers: [LTHALObservation] = []

    convenience init?(
        input: RouteIdentity, queue: DispatchQueue, trace: PlaybackTrace = PlaybackTrace()
    ) {
        guard let volume = DeviceVolume(input.device, scope: kAudioDevicePropertyScopeInput),
            InputDevice.matches(input.device, expected: input), volume.attached
        else { return nil }
        self.init(volume, queue: queue, trace: trace)
    }

    convenience init?(
        output: AudioDeviceID, queue: DispatchQueue, trace: PlaybackTrace = PlaybackTrace()
    ) {
        guard let volume = DeviceVolume(output, scope: kAudioDevicePropertyScopeOutput)
        else { return nil }
        self.init(volume, queue: queue, trace: trace)
    }

    private init(_ volume: DeviceVolume, queue: DispatchQueue, trace: PlaybackTrace) {
        self.trace = trace
        device = volume
        self.queue = queue
        session = OutputVolumeSession(controller: volume) { Thread.sleep(forTimeInterval: 0.02) }
    }

    func start(factor: Float?) -> Bool {
        let confirmed = factor.map { session.begin(factor: $0) } ?? session.boost()
        for channel in session.channels {
            let property = device.address(channel)
            let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                guard let self else { return }
                self.session.observe(channel, value: self.device.read(channel))
            }
            if let observation = LTHALObservation(
                object: device.object, property: property, queue: queue, handler: listener)
            {
                observers.append(observation)
            } else {
                trace.record(.volumeWatchUnavailable)
            }
        }
        trace.record(confirmed ? .volumeChanged : .volumeUnconfirmed)
        return confirmed
    }

    func restore() {
        observers.removeAll()
        switch session.end() {
        case .restored: trace.record(.volumeRestored)
        case .userAdjusted: trace.record(.volumeAdjusted)
        case .unconfirmed: trace.record(.volumeUnconfirmed)
        case .unchanged: break
        }
    }
}
