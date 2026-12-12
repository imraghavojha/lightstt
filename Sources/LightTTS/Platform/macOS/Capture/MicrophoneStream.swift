import AVFoundation
import Accelerate

protocol MicrophoneSink {
    mutating func store(_ frames: UnsafeBufferPointer<Float>)
}

extension Array: MicrophoneSink where Element == Float {
    mutating func store(_ frames: UnsafeBufferPointer<Float>) { append(contentsOf: frames) }
}

/// One converter per hardware stream. The audio tap and stop boundary serialize access.
/// Reuse the scratch buffer and drain the resampler's delayed frames exactly once.
final class MicrophoneStream {
    private let format: AVAudioFormat
    private var direct: Bool
    private let converter: AVAudioConverter
    private var output: AVAudioPCMBuffer
    private var received = false
    private var finished = false
    private(set) var failed = false

    init?(_ format: AVAudioFormat) {
        guard format.sampleRate.isFinite, format.sampleRate > 0, format.channelCount > 0,
            let target = AVAudioFormat(
                commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false),
            let converter = AVAudioConverter(from: format, to: target),
            let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: 2048)
        else { return nil }
        self.format = format
        direct =
            format.commonFormat == .pcmFormatFloat32 && format.sampleRate == 16000
            && format.channelCount == 1 && !format.isInterleaved
        self.converter = converter
        self.output = output
    }

    func receive<Sink: MicrophoneSink>(_ buffer: AVAudioPCMBuffer, into samples: inout Sink)
        -> Float?
    {
        guard !finished, !failed, buffer.frameLength > 0 else { return nil }
        guard buffer.format == format else {
            failed = true
            return nil
        }
        // Even a nominally identical converter may stage a large callback
        // across two meter updates. Once buffering starts, stay on that path
        // through Stop so later callbacks can never overtake delayed audio.
        if buffer.frameLength > 1024 { direct = false }
        received = true
        if direct, let data = buffer.floatChannelData?[0] {
            return append(data, count: Int(buffer.frameLength), into: &samples)
        }
        direct = false
        let capacity = ceil(Double(buffer.frameLength) * 16000 / format.sampleRate) + 128
        if capacity > Double(output.frameCapacity) {
            guard capacity < Double(UInt32.max),
                let larger = AVAudioPCMBuffer(
                    pcmFormat: converter.outputFormat, frameCapacity: AVAudioFrameCount(capacity))
            else {
                failed = true
                return nil
            }
            output = larger
        }
        return convert(buffer, into: &samples)
    }

    func finish<Sink: MicrophoneSink>(into samples: inout Sink) {
        guard !finished, !failed, received else { return }
        finished = true
        if !direct { _ = convert(nil, into: &samples) }
    }

    static func meter(_ data: UnsafePointer<Float>, count: Int) -> Float {
        var rms: Float = 0
        vDSP_rmsqv(data, 1, &rms, vDSP_Length(count))
        return rms
    }

    private func append<Sink: MicrophoneSink>(
        _ data: UnsafePointer<Float>, count: Int, into samples: inout Sink
    )
        -> Float?
    {
        guard count > 0 else { return nil }
        let rms = Self.meter(data, count: count)
        guard rms.isFinite else {
            failed = true
            return nil
        }
        samples.store(UnsafeBufferPointer(start: data, count: count))
        return min(1, rms * 8)
    }

    private func convert<Sink: MicrophoneSink>(_ input: AVAudioPCMBuffer?, into samples: inout Sink)
        -> Float?
    {
        var supplied = false
        var error: NSError?
        output.frameLength = 0
        let status = converter.convert(to: output, error: &error) { _, state in
            guard let input else {
                state.pointee = .endOfStream
                return nil
            }
            if supplied {
                state.pointee = .noDataNow
                return nil
            }
            supplied = true
            state.pointee = .haveData
            return input
        }
        guard error == nil, status != .error, let data = output.floatChannelData?[0] else {
            failed = true
            return nil
        }
        return append(data, count: Int(output.frameLength), into: &samples)
    }
}
