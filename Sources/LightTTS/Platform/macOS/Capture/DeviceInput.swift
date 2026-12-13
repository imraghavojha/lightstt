import AVFoundation
import Accelerate
import CoreAudio

/// A raw HAL callback is safe only for a single, unambiguous input stream.
/// Duplex, planar stereo, multistream and non-Float devices negotiate via AUHAL.
/// Do not change a device's format or buffer size to qualify for this path.
final class DeviceInput {
    private let id: AudioDeviceID
    private let registration: AudioDeviceIOProcID
    // Benchmark only. Fail the disposable test process if the HAL cannot
    // unregister before a C callback's retained context must be released.
    private final class Context {
        let id: AudioDeviceID
        let render: (UnsafePointer<AudioBufferList>, UnsafePointer<AudioTimeStamp>) -> Void
        init(
            _ id: AudioDeviceID,
            _ render: @escaping (UnsafePointer<AudioBufferList>, UnsafePointer<AudioTimeStamp>) ->
                Void
        ) {
            self.id = id
            self.render = render
        }
    }
    private let context: Context

    private static func count(_ id: AudioDeviceID, _ scope: AudioObjectPropertyScope) -> Int? {
        var key = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreams, mScope: scope,
            mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &key, 0, nil, &size) == noErr,
            size.isMultiple(of: UInt32(MemoryLayout<AudioStreamID>.size))
        else { return nil }
        return Int(size) / MemoryLayout<AudioStreamID>.size
    }

    private static func read(_ id: AudioDeviceID, _ selector: AudioObjectPropertySelector)
        -> UInt32?
    {
        var key = AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var value: UInt32 = 0
        var size: UInt32 = 4
        guard AudioObjectGetPropertyData(id, &key, 0, nil, &size, &value) == noErr, size == 4
        else { return nil }
        return value
    }

    static let capacity: UInt32 = 4096

    static func format(_ id: AudioDeviceID) -> AVAudioFormat? {
        guard count(id, kAudioDevicePropertyScopeOutput) == 0,
            count(id, kAudioDevicePropertyScopeInput) == 1,
            let slice = read(id, kAudioDevicePropertyBufferFrameSize),
            (1...capacity).contains(slice)
        else { return nil }
        var key = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamFormat, mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain)
        var stream = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout.size(ofValue: stream))
        guard AudioObjectGetPropertyData(id, &key, 0, nil, &size, &stream) == noErr,
            size == MemoryLayout.size(ofValue: stream),
            stream.mFormatID == kAudioFormatLinearPCM, stream.mBitsPerChannel == 32,
            stream.mFramesPerPacket == 1, stream.mBytesPerPacket == stream.mBytesPerFrame,
            stream.mFormatFlags & kAudioFormatFlagIsFloat != 0,
            stream.mFormatFlags & kAudioFormatFlagIsBigEndian == 0,
            (1...2).contains(stream.mChannelsPerFrame),
            stream.mBytesPerFrame == 4 * stream.mChannelsPerFrame,
            (8000...96000).contains(stream.mSampleRate)
        else { return nil }
        return AVAudioFormat(
            standardFormatWithSampleRate: stream.mSampleRate, channels: stream.mChannelsPerFrame)
    }

    init?(
        _ id: AudioDeviceID,
        render: @escaping (UnsafePointer<AudioBufferList>, UnsafePointer<AudioTimeStamp>) -> Void
    ) {
        self.id = id
        var proc: AudioDeviceIOProcID?
        let target = Context(id, render)
        context = target
        let code = AudioDeviceCreateIOProcID(
            id,
            { id, _, input, time, _, _, context in
                guard let context else { return kAudio_ParamError }
                let client = Unmanaged<Context>.fromOpaque(context).takeUnretainedValue()
                guard id == client.id else { return kAudio_ParamError }
                client.render(input, time)
                return noErr
            }, Unmanaged.passUnretained(target).toOpaque(), &proc)
        guard code == noErr, let proc else { return nil }
        registration = proc
    }

    deinit {
        precondition(AudioDeviceDestroyIOProcID(id, registration) == noErr)
        withExtendedLifetime(context) {}
    }

    func start() -> OSStatus { AudioDeviceStart(id, registration) }
    func stop() -> OSStatus { AudioDeviceStop(id, registration) }
    var running: UInt32? { Self.read(id, kAudioDevicePropertyDeviceIsRunning) }
    /// Bind the readback to this registration. An object ID alone cannot
    /// prove which streams this client has enabled.
    var activeDevice: AudioDeviceID? {
        var property = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyIOProcStreamUsage,
            mScope: kAudioDevicePropertyScopeInput, mElement: kAudioObjectPropertyElementMain)
        // Core Audio returns an opaque C function pointer as the ID. The
        // usage structure accepts that same ID as void*, without calling it.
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

    func matches(_ format: AVAudioFormat) -> Bool {
        running == 1 && Self.format(id) == format
    }
}

/// The device owns its input memory only until the callback returns. Copy
/// both channels without downmixing and leave the existing converter in charge.
enum InputPlanes {
    static func copy(
        _ input: AudioBuffer, to output: UnsafeMutablePointer<AudioBufferList>, frames: UInt32
    ) -> OSStatus {
        let planes = UnsafeMutableAudioBufferListPointer(output)
        guard let src = input.mData, (1...DeviceInput.capacity).contains(frames),
            (1...2).contains(planes.count), input.mNumberChannels == planes.count,
            input.mDataByteSize == frames * 4 * input.mNumberChannels,
            let first = planes[0].mData, planes[0].mDataByteSize == frames * 4
        else { return kAudio_ParamError }
        if planes.count == 1 {
            first.copyMemory(from: src, byteCount: Int(frames) * 4)
        } else {
            guard let second = planes[1].mData, planes[1].mDataByteSize == frames * 4
            else { return kAudio_ParamError }
            var pair = DSPSplitComplex(
                realp: first.assumingMemoryBound(to: Float.self),
                imagp: second.assumingMemoryBound(to: Float.self))
            vDSP_ctoz(
                src.assumingMemoryBound(to: DSPComplex.self), 2, &pair, 1, vDSP_Length(frames))
        }
        return noErr
    }
}
