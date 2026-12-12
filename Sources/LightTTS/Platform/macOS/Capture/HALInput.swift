import AVFoundation
import AudioToolbox
import Accelerate
import LightTTSCore
import LightTTSRuntime

/// Experiment only. No fallback permitted here. A rejection or unusable
/// format must fail the probe so it cannot pass by testing the AUHAL path.
final class HALInput: @unchecked Sendable {
    let format: AVAudioFormat
    private let id: AudioDeviceID
    private let render: InputRender
    private let registration: AudioDeviceIOProcID
    private let hardware = NSLock()
    private var running = false
    private var retired = false

    static func directFormat(_ id: AudioDeviceID) -> AVAudioFormat? {
        func count(_ scope: AudioObjectPropertyScope) -> Int {
            var key = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyStreams, mScope: scope,
                mElement: kAudioObjectPropertyElementMain)
            var size: UInt32 = 0
            guard AudioObjectGetPropertyDataSize(id, &key, 0, nil, &size) == noErr else {
                return -1
            }
            return Int(size) / MemoryLayout<AudioStreamID>.size
        }
        guard count(kAudioDevicePropertyScopeOutput) == 0,
            count(kAudioDevicePropertyScopeInput) == 1
        else { return nil }
        var key = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamFormat, mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain)
        var stream = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout.size(ofValue: stream))
        guard AudioObjectGetPropertyData(id, &key, 0, nil, &size, &stream) == noErr,
            stream.mFormatID == kAudioFormatLinearPCM, stream.mBitsPerChannel == 32,
            stream.mFramesPerPacket == 1,
            stream.mFormatFlags & kAudioFormatFlagIsFloat != 0,
            stream.mFormatFlags & kAudioFormatFlagIsBigEndian == 0,
            (1...2).contains(stream.mChannelsPerFrame),
            stream.mBytesPerFrame == 4 * stream.mChannelsPerFrame,
            (8000...96000).contains(stream.mSampleRate)
        else { return nil }
        return AVAudioFormat(
            standardFormatWithSampleRate: stream.mSampleRate, channels: stream.mChannelsPerFrame)
    }

    init(device: AudioDeviceID, queue: DispatchQueue, delivered: @escaping @Sendable (Bool) -> Void)
        throws
    {
        guard let physical = Self.directFormat(device) else { throw SpeechError.audio("Format") }
        id = device
        format = physical
        let reader = try InputRender(format: physical, queue: queue, delivered: delivered)
        render = reader
        var proc: AudioDeviceIOProcID?
        let code = AudioDeviceCreateIOProcIDWithBlock(&proc, device, nil) { _, input, time, _, _ in
            reader.push(input, time)
        }
        guard code == noErr, let proc else { throw SpeechError.audio("Registration") }
        registration = proc
    }

    deinit {
        if running { AudioDeviceStop(id, registration) }
        AudioDeviceDestroyIOProcID(id, registration)
    }

    /// Read back which input streams this exact procedure is receiving.
    var device: AudioDeviceID? {
        var property = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyIOProcStreamUsage,
            mScope: kAudioDevicePropertyScopeInput, mElement: kAudioObjectPropertyElementMain)
        let expected = unsafeBitCast(registration, to: UnsafeMutableRawPointer.self)
        var usage = AudioHardwareIOProcStreamUsage(
            mIOProc: expected, mNumberStreams: 1, mStreamIsOn: 0)
        var bytes = UInt32(MemoryLayout.size(ofValue: usage))
        guard AudioObjectGetPropertyData(id, &property, 0, nil, &bytes, &usage) == noErr,
            bytes == MemoryLayout.size(ofValue: usage), usage.mIOProc == expected,
            usage.mNumberStreams == 1, usage.mStreamIsOn != 0
        else { return nil }
        return id
    }

    var healthy: Bool {
        var property = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceIsRunning,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var active: UInt32 = 0
        var bytes: UInt32 = 4
        return AudioObjectGetPropertyData(id, &property, 0, nil, &bytes, &active) == noErr
            && active == 1 && Self.directFormat(id) == format
    }

    func start() throws {
        try hardware.withLock {
            guard !retired, AudioDeviceStart(id, registration) == noErr else {
                throw SpeechError.audio("Start")
            }
            running = true
        }
    }

    func drain(_ consume: (AVAudioPCMBuffer) -> Void) { render.drain(consume) }

    func seal() -> Bool {
        let status = render.packets.close()
        if status != .timedOut {
            if render.clock.advanced { Diagnostics.shared.record(.inputClockGap) }
            if render.clock.reversed { Diagnostics.shared.record(.inputClockReset) }
        }
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            hardware.withLock {
                retired = true
                if running {
                    let ok = AudioDeviceStop(id, registration) == noErr
                    if ok { running = false } else { Diagnostics.shared.record(.deviceStopFailed) }
                }
            }
        }
        return status == .complete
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

    // A converter can produce different samples when fed different chunk
    // boundaries. Restore the hardware boundaries in the consumer, including
    // the last short callback, using one reusable aligned scratch buffer.
    func consume(into scratch: AVAudioPCMBuffer, _ use: (AVAudioPCMBuffer) -> Void) {
        if count == 1 {
            pcm.frameLength = length
            use(pcm)
        } else {
            var offset = 0
            for index in 0..<count {
                let frames = lengths[index]
                scratch.frameLength = frames
                for channel in 0..<channels {
                    scratch.floatChannelData![channel].update(
                        from: planes[channel].advanced(by: offset), count: Int(frames))
                }
                use(scratch)
                offset += Int(frames)
            }
        }
        count = 0
        length = 0
    }
}

/// Only the HAL thread writes packets and cadence counters. Never grow the
/// recording, run a resampler, log, or call UI code in the render callback.
private final class InputRender: @unchecked Sendable {
    private let channels: Int
    let packets: CapturePackets<InputBlock>
    private let scratch: AVAudioPCMBuffer
    private let signal: DispatchSourceUserDataOr
    private let stride: UInt32
    private var first = true
    private(set) var clock = InputClock()

    init(
        format: AVAudioFormat, queue: DispatchQueue,
        delivered: @escaping @Sendable (Bool) -> Void
    ) throws {
        channels = Int(format.channelCount)
        let slice: UInt32 = 4096
        stride = UInt32(min(1_000_000, format.sampleRate * 0.06))
        guard slice <= 262_144, stride > 0 else {
            throw SpeechError.audio("Unsupported callback length.")
        }
        guard let workspace = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: slice)
        else { throw SpeechError.audio("Could not allocate a recording buffer.") }
        scratch = workspace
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
        packets.drain { $0.consume(into: scratch, consume) }
    }

    func push(
        _ input: UnsafePointer<AudioBufferList>, _ time: UnsafePointer<AudioTimeStamp>
    ) {
        var publish = false
        let status = packets.append { block in
            let list = input.pointee
            let buffer = list.mBuffers
            let width = UInt32(channels * 4)
            guard list.mNumberBuffers == 1, buffer.mNumberChannels == channels,
                buffer.mDataByteSize > 0, buffer.mDataByteSize % width == 0,
                buffer.mDataByteSize / width <= 4096, let base = buffer.mData
            else { return .failed }
            let frames = buffer.mDataByteSize / width
            guard
                block.append(
                    frames,
                    render: { destination in
                        let views = UnsafeMutableAudioBufferListPointer(destination)
                        if channels == 1 {
                            views[0].mData!.copyMemory(
                                from: base, byteCount: Int(buffer.mDataByteSize))
                        } else {
                            var pair = DSPSplitComplex(
                                realp: views[0].mData!.assumingMemoryBound(to: Float.self),
                                imagp: views[1].mData!.assumingMemoryBound(to: Float.self))
                            vDSP_ctoz(
                                base.assumingMemoryBound(to: DSPComplex.self), 2, &pair, 1,
                                vDSP_Length(frames))
                        }
                        return noErr
                    })
            else { return .failed }
            let stamp = time.pointee
            clock.observe(
                stamp.mFlags.contains(.sampleTimeValid) ? stamp.mSampleTime : nil, frames: frames)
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
