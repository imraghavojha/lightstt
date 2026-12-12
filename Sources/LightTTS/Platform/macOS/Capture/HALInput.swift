import AVFoundation
import AudioToolbox
import LightTTSCore
import LightTTSRuntime

/// An input-only HAL unit. Opening the input independent of any output avoids
/// negotiating the chosen microphone against the system playback format.
/// Setup, route checks and teardown run on one per-capture queue.
final class HALInput {
    private let unit: AudioUnit
    let format: AVAudioFormat
    private let render: InputRender
    private var running = false

    init(device: AudioDeviceID, queue: DispatchQueue, delivered: @escaping @Sendable (Bool) -> Void)
        throws
    {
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
        unit = instance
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
        if running { AudioOutputUnitStop(unit) }
        AudioUnitUninitialize(unit)
        AudioComponentInstanceDispose(unit)
        withExtendedLifetime(render) {}
    }

    func start() throws {
        try Self.require(AudioOutputUnitStart(unit))
        running = true
    }

    func drain(_ consume: (AVAudioPCMBuffer) -> Void) {
        render.packets.drain { $0.consume(consume) }
    }
    func seal() -> Bool { render.packets.seal() }

    var device: AudioDeviceID? {
        Self.readUInt(unit, kAudioOutputUnitProperty_CurrentDevice)
    }

    var healthy: Bool {
        guard Self.readUInt(unit, kAudioOutputUnitProperty_IsRunning) == 1,
            let stream = try? Self.hardwareStream(unit)
        else { return false }
        return stream.mSampleRate == format.sampleRate
            && stream.mChannelsPerFrame == format.channelCount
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
        guard hardware.mSampleRate.isFinite, hardware.mSampleRate > 0,
            hardware.mChannelsPerFrame > 0,
            let format = AVAudioFormat(
                standardFormatWithSampleRate: hardware.mSampleRate,
                channels: hardware.mChannelsPerFrame)
        else { throw unavailable }
        var source = format.streamDescription.pointee
        try require(
            AudioUnitSetProperty(
                unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Output, 1,
                &source, UInt32(MemoryLayout.size(ofValue: source))))
        return format
    }
}

/// The render thread writes directly to the unused tail of a preallocated
/// planar buffer. The consumer sets frameLength once, after acquiring the slot.
final class InputBlock {
    private let pcm: AVAudioPCMBuffer
    private let planes: UnsafePointer<UnsafeMutablePointer<Float>>
    private let list: UnsafeMutableAudioBufferListPointer
    private let capacity: UInt32
    private let channels: Int
    private(set) var length: UInt32 = 0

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
        guard frames > 0, frames <= capacity - length else { return false }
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
        length += frames
        return true
    }

    func consume(_ use: (AVAudioPCMBuffer) -> Void) {
        pcm.frameLength = length
        use(pcm)
        length = 0
    }
}

/// Only the HAL thread writes packets and cadence counters. Never grow the
/// recording, run a resampler, log, or call UI code in the render callback.
private final class InputRender {
    private let unit: AudioUnit
    let packets: CapturePackets<InputBlock>
    private let signal: DispatchSourceUserDataOr
    private let stride: UInt32
    private var first = true

    init(
        unit: AudioUnit, format: AVAudioFormat, queue: DispatchQueue,
        delivered: @escaping @Sendable (Bool) -> Void
    ) throws {
        self.unit = unit
        var maximum: UInt32 = 0
        var size: UInt32 = 4
        let status = AudioUnitGetProperty(
            unit, kAudioUnitProperty_MaximumFramesPerSlice,
            kAudioUnitScope_Global, 0, &maximum, &size)
        let slice = status == noErr ? max(maximum, 1024) : 4096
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

    func pull(
        _ flags: UnsafeMutablePointer<AudioUnitRenderActionFlags>,
        _ time: UnsafePointer<AudioTimeStamp>, _ bus: UInt32,
        _ frames: UInt32
    ) -> OSStatus {
        guard frames > 0 else { return noErr }
        var publish = false
        let status = packets.append { block in
            guard
                block.append(
                    frames,
                    render: { buffers in
                        AudioUnitRender(unit, flags, time, bus, frames, buffers)
                    })
            else { return .failed }
            publish = first || block.length >= stride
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
        return noErr
    }
}
