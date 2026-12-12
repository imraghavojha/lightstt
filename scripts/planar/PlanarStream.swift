import Accelerate
import AudioToolbox
import AVFoundation

/// An experiment. Same native planar Float32 input, output shape and
/// metering. Every supplied hardware boundary has an independent read.
final class PlanarStream {
    private let unit: AudioConverterRef
    private let format: AVAudioFormat
    private var dest = [Float](repeating: 0, count: 2048)
    private var direct: Bool
    private var finished = false
    private var received = false
    private(set) var failed = false
    private var planes: UnsafePointer<UnsafeMutablePointer<Float>>?
    private var start = 0
    private var length: UInt32 = 0
    private let channels: UInt32
    private let rate: Double
    private var offset: UInt32 = 0
    private var supplyAll: Bool
    private static let waiting: OSStatus = -65
    init?(_ format: AVAudioFormat, variant: Int = 3) {
        guard format.commonFormat == .pcmFormatFloat32, !format.isInterleaved,
            format.sampleRate > 0,
            let output = AVAudioFormat(
                commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)
        else { return nil }
        self.channels = format.channelCount
        self.rate = format.sampleRate
        self.format = format
        direct = format.sampleRate == 16000 && format.channelCount == 1
        var a = format.streamDescription.pointee
        var b = output.streamDescription.pointee
        var result: AudioConverterRef?
        guard AudioConverterNew(&a, &b, &result) == noErr, let result else { return nil }
        unit = result
        supplyAll = variant & 1 == 0
        if variant & 2 != 0, let layout = format.channelLayout {
            let bytes =
                MemoryLayout<AudioChannelLayout>.size - MemoryLayout<AudioChannelDescription>.size
                + Int(layout.layout.pointee.mNumberChannelDescriptions)
                * MemoryLayout<AudioChannelDescription>.stride
            guard
                AudioConverterSetProperty(
                    unit, kAudioConverterInputChannelLayout, UInt32(bytes), layout.layout) == noErr
            else { return nil }
            if let layout = output.channelLayout {
                let out =
                    MemoryLayout<AudioChannelLayout>.size
                    - MemoryLayout<AudioChannelDescription>.size + Int(
                        layout.layout.pointee.mNumberChannelDescriptions)
                    * MemoryLayout<AudioChannelDescription>.stride
                guard
                    AudioConverterSetProperty(
                        unit, kAudioConverterOutputChannelLayout, UInt32(out), layout.layout)
                        == noErr
                else { return nil }
            }
        }
    }
    deinit { AudioConverterDispose(unit) }

    private static let supply: AudioConverterComplexInputDataProc = {
        _, requested, target, packetDescriptions, raw in
        guard let raw else { return -1 }
        let source = Unmanaged<PlanarStream>.fromOpaque(raw).takeUnretainedValue()
        guard let audio = source.planes else {
            requested.pointee = 0
            return noErr
        }
        let left = source.length - source.offset
        if left == 0 {
            requested.pointee = 0
            return PlanarStream.waiting
        }
        let frames = source.supplyAll ? left : min(left, requested.pointee)
        let channels = source.channels
        guard target.pointee.mNumberBuffers == channels, frames > 0 else { return -1 }
        let list = UnsafeMutableAudioBufferListPointer(target)
        for i in 0..<Int(channels) {
            list[i] = AudioBuffer(
                mNumberChannels: 1, mDataByteSize: 4 * frames,
                mData: audio[i].advanced(by: source.start + Int(source.offset)))
        }
        source.offset += frames
        requested.pointee = frames
        return noErr
    }

    func receive(
        _ audio: UnsafePointer<UnsafeMutablePointer<Float>>, offset: Int, length: UInt32,
        into samples: inout [Float]
    ) -> Float? {
        guard !finished, !failed, length > 0 else { return nil }
        if length > 1024 { direct = false }
        received = true
        if direct {
            return append(audio[0].advanced(by: offset), count: Int(length), samples: &samples)
        }
        let capacity = Int(ceil(Double(length) * 16000 / rate)) + 128
        if capacity > dest.count { dest = [Float](repeating: 0, count: capacity) }
        return convert(audio, start: offset, length: length, into: &samples)
    }
    func finish(into samples: inout [Float]) {
        guard !finished, !failed, received else { return }
        finished = true
        if !direct { _ = convert(nil, start: 0, length: 0, into: &samples) }
    }
    private func convert(
        _ audio: UnsafePointer<UnsafeMutablePointer<Float>>?, start: Int, length: UInt32,
        into samples: inout [Float]
    ) -> Float? {
        self.planes = audio
        self.start = start
        self.length = length
        self.offset = 0
        defer { self.planes = nil }
        return dest.withUnsafeMutableBufferPointer { frames in
            var out = AudioBufferList(
                mNumberBuffers: 1,
                mBuffers: AudioBuffer(
                    mNumberChannels: 1, mDataByteSize: UInt32(frames.count * 4),
                    mData: frames.baseAddress))
            var count = UInt32(frames.count)
            let status = AudioConverterFillComplexBuffer(
                unit, Self.supply, Unmanaged.passUnretained(self).toOpaque(), &count, &out, nil)
            guard (status == noErr || status == Self.waiting), count <= frames.count,
                offset == length
            else {
                failed = true
                return nil
            }
            return append(frames.baseAddress!, count: Int(count), samples: &samples)
        }
    }
    private func append(_ data: UnsafePointer<Float>, count: Int, samples: inout [Float]) -> Float?
    {
        guard count > 0 else { return nil }
        let rms = MicrophoneStream.meter(data, count: count)
        guard rms.isFinite else {
            failed = true
            return nil
        }
        samples.append(contentsOf: UnsafeBufferPointer(start: data, count: count))
        return min(1, rms * 8)
    }
}
