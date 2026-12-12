import AVFoundation

/// One converter per hardware stream. The audio tap and stop boundary serialize access.
/// Reuse the scratch buffer and drain the resampler's delayed frames exactly once.
final class MicrophoneStream {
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
        self.converter = converter
        self.output = output
    }

    func receive(_ buffer: AVAudioPCMBuffer, into samples: inout [Float]) -> Float? {
        guard !finished, !failed, buffer.frameLength > 0 else { return nil }
        guard buffer.format == converter.inputFormat else {
            failed = true
            return nil
        }
        let capacity = ceil(Double(buffer.frameLength) * 16000 / buffer.format.sampleRate) + 128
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
        received = true
        let start = samples.count
        convert(buffer, into: &samples)
        guard samples.count > start else { return nil }
        let sum = samples[start...].reduce(Float.zero) { $0 + $1 * $1 }
        return min(1, sqrt(sum / Float(samples.count - start)) * 8)
    }

    func finish(into samples: inout [Float]) {
        guard !finished, !failed, received else { return }
        finished = true
        convert(nil, into: &samples)
    }

    private func convert(_ input: AVAudioPCMBuffer?, into samples: inout [Float]) {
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
            return
        }
        samples.append(contentsOf: UnsafeBufferPointer(start: data, count: Int(output.frameLength)))
    }
}
