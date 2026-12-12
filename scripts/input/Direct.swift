import AudioToolbox
import AVFoundation
import Accelerate
import LightTTSCore
import LightTTSRuntime

/// Prototype. Restricted to a single, input-only floating-point stream on
/// the hosted VM. No property writes, audio output or route changes.
final class HALInput: @unchecked Sendable {
    let format: AVAudioFormat
    private let id: AudioDeviceID
    private let render: DirectRender
    private var registration: AudioDeviceIOProcID?
    private let hardware = NSLock()
    private var running = false
    private var retired = false

    static func format(_ id: AudioDeviceID) -> AVAudioFormat? {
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
            stream.mChannelsPerFrame == 2, stream.mSampleRate == 48000
        else { return nil }
        return AVAudioFormat(
            standardFormatWithSampleRate: stream.mSampleRate, channels: stream.mChannelsPerFrame)
    }
    init(device: AudioDeviceID, queue: DispatchQueue, delivered: @escaping @Sendable (Bool) -> Void)
        throws
    {
        guard let actual = Self.format(device) else { throw SpeechError.audio("Unverified input") }
        id = device
        format = actual
        render = DirectRender(device: device, format: actual, queue: queue, delivered: delivered)
        guard
            AudioDeviceCreateIOProcID(
                device,
                { id, _, input, time, _, _, ctx in
                    guard let ctx else { return -1 }
                    return Unmanaged<DirectRender>.fromOpaque(ctx).takeUnretainedValue().read(
                        id, input, time)
                }, Unmanaged.passUnretained(render).toOpaque(), &registration) == noErr,
            registration != nil
        else { throw SpeechError.audio("Registration failed") }
    }
    deinit {
        if let registration {
            if running { precondition(AudioDeviceStop(id, registration) == noErr) }
            precondition(AudioDeviceDestroyIOProcID(id, registration) == noErr)
        }
        withExtendedLifetime(render) {}
    }
    var device: AudioDeviceID? { render.verified }
    var healthy: Bool { device == id && Self.format(id) == format }
    func start() throws {
        try hardware.withLock {
            guard !retired, let registration, AudioDeviceStart(id, registration) == noErr else {
                throw SpeechError.audio("Open failed")
            }
            running = true
        }
        guard render.open.wait(timeout: .now() + .seconds(1)) == .success, render.verified == id
        else { throw SpeechError.audio("Input not confirmed") }
    }
    func seal() -> Bool {
        let status = render.packets.close()
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            hardware.withLock {
                retired = true
                if running, let registration {
                    precondition(AudioDeviceStop(id, registration) == noErr)
                    running = false
                }
            }
        }
        return status == .complete
    }
    func drain(_ consume: (AVAudioPCMBuffer) -> Void) { render.drain(consume) }
}

private final class DirectRender {
    let packets: CapturePackets<InputBlock>
    let open = DispatchSemaphore(value: 0)
    private let scratch: AVAudioPCMBuffer
    private let signal: DispatchSourceUserDataOr
    private let expected: AudioDeviceID
    private var clock = InputClock()
    private var first = true
    private(set) var verified: AudioDeviceID?

    init(
        device: AudioDeviceID, format: AVAudioFormat, queue: DispatchQueue,
        delivered: @escaping @Sendable (Bool) -> Void
    ) {
        expected = device
        scratch = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!
        packets = CapturePackets(
            slots: (0..<16).map { _ in InputBlock(format: format, capacity: 6976)! })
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
    func read(
        _ id: AudioDeviceID, _ input: UnsafePointer<AudioBufferList>,
        _ time: UnsafePointer<AudioTimeStamp>
    ) -> OSStatus {
        var publish = false
        let status = packets.append { block in
            let shape = input.pointee
            let buf = shape.mBuffers
            guard id == expected, shape.mNumberBuffers == 1, buf.mNumberChannels == 2,
                buf.mDataByteSize % 8 == 0, buf.mDataByteSize <= 32768, let data = buf.mData
            else { return .failed }
            let frames = buf.mDataByteSize / 8
            guard
                block.append(
                    frames,
                    render: { list in
                        let views = UnsafeMutableAudioBufferListPointer(list)
                        var pair = DSPSplitComplex(
                            realp: views[0].mData!.assumingMemoryBound(to: Float.self),
                            imagp: views[1].mData!.assumingMemoryBound(to: Float.self))
                        vDSP_ctoz(
                            data.assumingMemoryBound(to: DSPComplex.self), 2, &pair, 1,
                            vDSP_Length(frames))
                        return noErr
                    })
            else { return .failed }
            clock.observe(
                time.pointee.mFlags.contains(.sampleTimeValid) ? time.pointee.mSampleTime : nil,
                frames: frames)
            publish = first || block.full || block.length >= 2880
            if first {
                verified = id
                first = false
                open.signal()
            }
            return publish ? .publish : .buffered
        }
        switch status {
        case .accepted: if publish { signal.or(data: 1) }
        case .failed: signal.or(data: 2)
        case .closed: break
        }
        return noErr
    }
}
