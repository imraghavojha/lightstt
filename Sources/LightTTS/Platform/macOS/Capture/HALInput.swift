import AVFoundation
import AudioToolbox
import LightTTSCore
import LightTTSRuntime

/// An input-only HAL unit. Opening the input independent of any output avoids
/// negotiating the chosen microphone against the system playback format.
/// The capture queue owns setup, route checks and conversion. Stop may
/// run independently of a stalled conversion. The hardware lock serializes
/// start and stop without ever waiting on either operation from the UI.
final class HALInput: @unchecked Sendable {
    private enum Source {
        case device(DeviceInput)
        case unit(AudioUnit)
    }
    private let source: Source
    let format: AVAudioFormat
    private let render: InputRender
    private let hardware = NSLock()
    private var running = false
    private var retired = false
    private let attempt: Diagnostics.Attempt
    private let readback = DispatchGroup()
    private var finalDevice: AudioDeviceID?

    // Called on the converter queue after seal. A delayed readback fails
    // the take closed rather than letting the shutdown stall another open.
    var sealedDevice: AudioDeviceID? {
        guard readback.wait(timeout: .now() + .milliseconds(500)) == .success else { return nil }
        return finalDevice
    }

    init(
        device: AudioDeviceID, queue: DispatchQueue, preferDirect: Bool,
        attempt: Diagnostics.Attempt = Diagnostics.shared.context(),
        delivered: @escaping @Sendable (Bool) -> Void
    )
        throws
    {
        self.attempt = attempt
        if preferDirect, let direct = DeviceInput.format(device),
            let reader = try? InputRender(
                unit: nil, format: direct, queue: queue, delivered: delivered),
            let client = DeviceInput(device, render: reader.push), client.activeDevice == device
        {
            source = .device(client)
            render = reader
            format = direct
            return
        }
        var description = AudioComponentDescription(
            componentType: kAudioUnitType_Output,
            componentSubType: kAudioUnitSubType_HALOutput,
            componentManufacturer: kAudioUnitManufacturer_Apple,
            componentFlags: 0, componentFlagsMask: 0)
        guard let component = AudioComponentFindNext(nil, &description) else {
            throw Self.unavailable
        }
        var instance: AudioUnit?
        try Self.require(AudioComponentInstanceNew(component, &instance))
        guard let instance else { throw Self.unavailable }
        let unit = instance
        source = .unit(unit)
        do {
            try Self.bind(instance, to: device)
            format = try Self.negotiate(instance)
            render = try InputRender(
                unit: instance, format: format, queue: queue, delivered: delivered)
        } catch {
            AudioComponentInstanceDispose(instance)
            throw error
        }
        var callback = AURenderCallbackStruct(
            inputProc: { raw, flags, timestamp, bus, count, _ in
                Unmanaged<InputRender>.fromOpaque(raw).takeUnretainedValue().pull(
                    flags, timestamp, bus, count)
            }, inputProcRefCon: Unmanaged.passUnretained(render).toOpaque())
        try Self.require(
            AudioUnitSetProperty(
                unit, kAudioOutputUnitProperty_SetInputCallback, kAudioUnitScope_Global, 0,
                &callback, UInt32(MemoryLayout.size(ofValue: callback))))
        try Self.require(AudioUnitInitialize(unit))
    }

    deinit {
        if running { _ = stopDevice() }
        if case .unit(let unit) = source {
            AudioUnitUninitialize(unit)
            AudioComponentInstanceDispose(unit)
        }
        withExtendedLifetime(render) {}
    }

    func start() throws {
        try hardware.withLock {
            guard !retired else { throw CancellationError() }
            switch source {
            case .device(let client): try Self.require(client.start())
            case .unit(let unit): try Self.require(AudioOutputUnitStart(unit))
            }
            running = true
        }
    }

    func drain(_ consume: (AVAudioPCMBuffer) -> Void) {
        render.drain(consume)
    }
    private(set) var timingGap = InputClock.Interval.none

    func seal() -> Bool {
        let status = render.packets.close()
        switch status {
        case .complete: break
        case .overflow: Diagnostics.shared.record(.renderOverrun, attempt: attempt)
        case .failed: Diagnostics.shared.record(.renderFailure, attempt: attempt)
        case .timedOut: Diagnostics.shared.record(.renderTimeout, attempt: attempt)
        }
        // A timed-out writer still owns the clock. Never race it.
        if status != .timedOut {
            if render.clock.advanced {
                LaunchTrace.mark("capture-clock-gap")
                Diagnostics.shared.record(.inputClockGap, attempt: attempt)
            }
            timingGap = render.clock.longest
            switch timingGap {
            case .none: break
            case .atLeast10ms: Diagnostics.shared.record(.hostGap10ms, attempt: attempt)
            case .atLeast100ms: Diagnostics.shared.record(.hostGap100ms, attempt: attempt)
            case .atLeast1s: Diagnostics.shared.record(.hostGap1s, attempt: attempt)
            }
            if render.clock.reversed {
                LaunchTrace.mark("capture-clock-reset")
                Diagnostics.shared.record(.inputClockReset, attempt: attempt)
            }
        }
        // Even if draining takes seconds, stop using the device promptly.
        // Retain the unit and its render callback until Stop has returned.
        readback.enter()
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            hardware.withLock {
                retired = true
                // An AUHAL property query racing AudioOutputUnitStop may have to
                // wait for the entire device teardown. Take the final reading
                // on the teardown lane, before stopping, and publish it once.
                // An unchanged UID can still publish a new sample rate or
                // channel count. The listener may be in flight when Stop
                // seals the producer. Recheck the negotiated format too.
                finalDevice = running && !healthy ? nil : device
                readback.leave()
                if running {
                    let result = stopDevice()
                    if result == noErr { running = false }
                    if result == noErr, verifiedStopped {
                        Diagnostics.shared.record(.captureClosed, attempt: attempt)
                    } else {
                        Diagnostics.shared.record(.deviceStopFailed, attempt: attempt)
                    }
                }
            }
        }
        return status == .complete
    }

    private func stopDevice() -> OSStatus {
        switch source {
        case .device(let client): return client.stop()
        case .unit(let unit): return AudioOutputUnitStop(unit)
        }
    }

    private var verifiedStopped: Bool {
        switch source {
        case .device(let client): return client.running == 0
        case .unit(let unit): return Self.readUInt(unit, kAudioOutputUnitProperty_IsRunning) == 0
        }
    }

    var device: AudioDeviceID? {
        switch source {
        case .device(let client): return client.activeDevice
        case .unit(let unit): return Self.readUInt(unit, kAudioOutputUnitProperty_CurrentDevice)
        }
    }

    // A running AUHAL can still answer with its negotiated format just
    // after a device changes profiles. Read the device clock separately
    // on the control lane, including at Stop, never on the render thread.
    private func clockMatches() -> Bool {
        guard let device else { return false }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyNominalSampleRate,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var rate: Float64 = 0
        var size = UInt32(MemoryLayout.size(ofValue: rate))
        return AudioObjectGetPropertyData(device, &address, 0, nil, &size, &rate) == noErr
            && size == MemoryLayout.size(ofValue: rate) && rate == format.sampleRate
    }

    var healthy: Bool {
        guard clockMatches() else { return false }
        switch source {
        case .device(let client): return client.matches(format)
        case .unit(let unit):
            guard Self.readUInt(unit, kAudioOutputUnitProperty_IsRunning) == 1,
                let stream = try? Self.hardwareStream(unit)
            else { return false }
            return stream.mSampleRate == format.sampleRate
                && stream.mChannelsPerFrame == format.channelCount
        }
    }

    private static var unavailable: SpeechError {
        .audio("Could not open the selected microphone.")
    }

    private static func require(_ status: OSStatus) throws {
        if status != noErr { throw unavailable }
    }

    private static func readUInt(
        _ unit: AudioUnit, _ key: AudioUnitPropertyID,
        scope: AudioUnitScope = kAudioUnitScope_Global
    ) -> UInt32? {
        var result: UInt32 = 0
        var size: UInt32 = 4
        guard AudioUnitGetProperty(unit, key, scope, 0, &result, &size) == noErr,
            size == 4
        else { return nil }
        return result
    }

    private static func bind(_ unit: AudioUnit, to device: AudioDeviceID) throws {
        var on: UInt32 = 1
        var off: UInt32 = 0
        try require(
            AudioUnitSetProperty(
                unit, kAudioOutputUnitProperty_EnableIO, kAudioUnitScope_Input, 1, &on, 4))
        try require(
            AudioUnitSetProperty(
                unit, kAudioOutputUnitProperty_EnableIO, kAudioUnitScope_Output, 0, &off, 4))
        guard readUInt(unit, kAudioOutputUnitProperty_EnableIO, scope: kAudioUnitScope_Output) == 0
        else { throw unavailable }
        var choice = device
        try require(
            AudioUnitSetProperty(
                unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0, &choice, 4)
        )
        guard readUInt(unit, kAudioOutputUnitProperty_CurrentDevice) == device else {
            throw unavailable
        }
    }

    private static func hardwareStream(_ unit: AudioUnit) throws -> AudioStreamBasicDescription {
        var hardware = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout.size(ofValue: hardware))
        try require(
            AudioUnitGetProperty(
                unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, 1, &hardware, &size))
        return hardware
    }

    private static func negotiate(_ unit: AudioUnit) throws -> AVAudioFormat {
        let hardware = try hardwareStream(unit)
        let channels = hardware.mChannelsPerFrame
        let rate = hardware.mSampleRate
        guard rate.isFinite, rate > 0, channels > 0, channels <= 64 else { throw unavailable }
        let format: AVAudioFormat
        if let standard = AVAudioFormat(standardFormatWithSampleRate: rate, channels: channels) {
            format = standard
        } else if let layout = AVAudioChannelLayout(
            layoutTag: kAudioChannelLayoutTag_DiscreteInOrder | channels)
        {
            format = AVAudioFormat(standardFormatWithSampleRate: rate, channelLayout: layout)
        } else {
            throw unavailable
        }
        var source = format.streamDescription.pointee
        try require(
            AudioUnitSetProperty(
                unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Output, 1,
                &source, UInt32(MemoryLayout.size(ofValue: source))))
        return format
    }
}

/// The render thread writes directly to the unused tail of a preallocated
/// planar buffer. The consumer sets frameLength only after acquiring the slot.
final class InputBlock {
    private let pcm: AVAudioPCMBuffer
    private let planes: UnsafePointer<UnsafeMutablePointer<Float>>
    private let list: UnsafeMutableAudioBufferListPointer
    private let capacity: UInt32
    private let channels: Int
    private(set) var length: UInt32 = 0
    private var lengths = [UInt32](repeating: 0, count: 128)
    private var count = 0
    var full: Bool { count == lengths.count }

    init?(format: AVAudioFormat, capacity: UInt32) {
        guard let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity),
            let planes = pcm.floatChannelData, !format.isInterleaved
        else { return nil }
        self.pcm = pcm
        self.planes = planes
        self.capacity = capacity
        channels = Int(format.channelCount)
        list = AudioBufferList.allocate(maximumBuffers: channels)
        list.unsafeMutablePointer.pointee.mNumberBuffers = format.channelCount
    }

    deinit { list.unsafeMutablePointer.deallocate() }

    func append(_ frames: UInt32, render: (UnsafeMutablePointer<AudioBufferList>) -> OSStatus)
        -> Bool
    {
        guard frames > 0, !full, frames <= capacity - length else { return false }
        let size = frames * 4
        for channel in list.indices {
            list[channel] = AudioBuffer(
                mNumberChannels: 1, mDataByteSize: size,
                mData: planes[channel].advanced(by: Int(length)))
        }
        guard render(list.unsafeMutablePointer) == noErr, list.count == channels
        else { return false }
        for channel in list.indices {
            let buffer = list[channel]
            guard
                buffer.mData == UnsafeMutableRawPointer(planes[channel].advanced(by: Int(length))),
                buffer.mNumberChannels == 1, buffer.mDataByteSize == size
            else { return false }
        }
        lengths[count] = frames
        count += 1
        length += frames
        return true
    }

    // Preserve each hardware boundary. The converter borrows its input
    // synchronously. Once a prefix is consumed, it is free space for the
    // next packet. That packet may be longer than the consumed prefix.
    func consume(_ use: (AVAudioPCMBuffer) -> Void) {
        var offset = 0
        for index in 0..<count {
            let frames = lengths[index]
            if offset != 0 {
                for channel in 0..<channels {
                    let start = planes[channel]
                    memmove(
                        start, start.advanced(by: offset), Int(frames) * MemoryLayout<Float>.stride)
                }
            }
            pcm.frameLength = frames
            use(pcm)
            offset += Int(frames)
        }
        count = 0
        length = 0
    }
}

/// Only the HAL thread writes packets and cadence counters. Never grow the
/// recording, run a resampler, log, or call UI code in the render callback.
private final class InputRender {
    private let unit: AudioUnit?
    let packets: CapturePackets<InputBlock>
    private let signal: DispatchSourceUserDataOr
    private let stride: UInt32
    private var first = true
    private(set) var clock = InputClock()

    init(
        unit: AudioUnit?, format: AVAudioFormat, queue: DispatchQueue,
        delivered: @escaping @Sendable (Bool) -> Void
    ) throws {
        self.unit = unit
        clock = InputClock(
            sampleRate: format.sampleRate, hostFrequency: AudioGetHostClockFrequency())
        var maximum: UInt32 = 0
        var size: UInt32 = 4
        let slice: UInt32
        if let unit {
            let status = AudioUnitGetProperty(
                unit, kAudioUnitProperty_MaximumFramesPerSlice,
                kAudioUnitScope_Global, 0, &maximum, &size)
            slice = status == noErr ? max(maximum, 1024) : 4096
        } else {
            slice = DeviceInput.capacity
        }
        stride = UInt32(min(1_000_000, format.sampleRate * 0.06))
        guard slice <= 262_144, stride > 0 else {
            throw SpeechError.audio("Unsupported callback length.")
        }
        let capacity = slice + stride
        let bytes = UInt64(capacity) * UInt64(format.channelCount) * 4
        guard bytes <= 1_048_576 else { throw SpeechError.audio("Unsupported microphone format.") }
        let slots = min(16, 4_194_304 / Int(bytes))
        var storage = [InputBlock]()
        for _ in 0..<slots {
            guard let packet = InputBlock(format: format, capacity: capacity) else {
                throw SpeechError.audio("Could not allocate microphone buffers.")
            }
            storage.append(packet)
        }
        packets = CapturePackets(slots: storage)
        signal = DispatchSource.makeUserDataOrSource(queue: queue)
        signal.setEventHandler { [weak self] in
            guard let self else { return }
            delivered(self.signal.data & 2 != 0)
        }
        signal.activate()
    }

    deinit { signal.cancel() }

    func drain(_ consume: (AVAudioPCMBuffer) -> Void) {
        packets.drain { $0.consume(consume) }
    }

    func pull(
        _ flags: UnsafeMutablePointer<AudioUnitRenderActionFlags>,
        _ time: UnsafePointer<AudioTimeStamp>, _ bus: UInt32,
        _ frames: UInt32
    ) -> OSStatus {
        guard frames > 0 else { return noErr }
        guard let unit else { return kAudio_ParamError }
        append(frames, at: time) { buffers in
            AudioUnitRender(unit, flags, time, bus, frames, buffers)
        }
        return noErr
    }

    func push(_ input: UnsafePointer<AudioBufferList>, _ time: UnsafePointer<AudioTimeStamp>) {
        guard input.pointee.mNumberBuffers == 1 else {
            append(0, at: time) { _ in kAudio_ParamError }
            return
        }
        let buffer = input.pointee.mBuffers
        let width = max(1, min(2, buffer.mNumberChannels)) * 4
        let frames = buffer.mDataByteSize / width
        append(frames, at: time) { destination in
            InputPlanes.copy(buffer, to: destination, frames: frames)
        }
    }

    private func append(
        _ frames: UInt32, at time: UnsafePointer<AudioTimeStamp>,
        render: (UnsafeMutablePointer<AudioBufferList>) -> OSStatus
    ) {
        var publish = false
        let status = packets.append { block in
            guard block.append(frames, render: render) else { return .failed }
            let stamp = time.pointee
            clock.observe(
                stamp.mFlags.contains(.sampleTimeValid) ? stamp.mSampleTime : nil, frames: frames,
                host: stamp.mFlags.contains(.hostTimeValid) ? stamp.mHostTime : nil)
            publish = first || block.full || block.length >= stride
            first = false
            return publish ? .publish : .buffered
        }
        switch status {
        case .accepted:
            if publish { signal.or(data: 1) }
        case .failed:
            signal.or(data: 2)
        case .closed:
            break
        }
    }
}
