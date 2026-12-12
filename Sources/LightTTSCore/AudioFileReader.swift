import AVFoundation
import Foundation

public enum AudioFileReader {
    public static func read(_ url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url)
        let input = file.processingFormat
        guard input.sampleRate.isFinite, input.sampleRate > 0, file.length >= 0 else {
            throw SpeechError.audio("Invalid audio file")
        }
        if input.sampleRate == 16000, input.channelCount == 1,
            input.commonFormat == .pcmFormatFloat32
        {
            return try readMono(file)
        }
        guard let frames = AVAudioFrameCount(exactly: file.length),
            let target = AVAudioFormat(
                commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false),
            let converter = AVAudioConverter(from: input, to: target),
            let source = AVAudioPCMBuffer(pcmFormat: input, frameCapacity: frames)
        else { throw SpeechError.audio("Unsupported audio file") }
        try file.read(into: source)
        let length = ceil(Double(source.frameLength) * 16000 / input.sampleRate) + 1024
        guard let capacity = AVAudioFrameCount(exactly: length),
            let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity)
        else { throw SpeechError.audio("Cannot allocate audio buffer") }
        var supplied = false
        var error: NSError?
        let status = converter.convert(to: output, error: &error) { _, status in
            if supplied {
                status.pointee = .endOfStream
                return nil
            }
            supplied = true
            status.pointee = .haveData
            return source
        }
        if let error { throw error }
        guard status != .error, let data = output.floatChannelData?[0] else {
            throw SpeechError.audio("Cannot read audio samples")
        }
        return Array(UnsafeBufferPointer(start: data, count: Int(output.frameLength)))
    }

    /// History and native fixtures are already in the inference format.
    /// Avoid a second full-take buffer, resampling and converter tail padding.
    private static func readMono(_ file: AVAudioFile) throws -> [Float] {
        let length = file.length
        guard length > 0 else { return [] }
        let frames = AVAudioFrameCount(min(16_384, length))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frames)
        else { throw SpeechError.audio("Cannot allocate audio buffer") }
        var samples = [Float]()
        samples.reserveCapacity(min(Int(length), 16_000 * 60 * 30))
        while true {
            try Task.checkCancellation()
            try file.read(into: buffer, frameCount: frames)
            guard buffer.frameLength > 0 else { break }
            guard let data = buffer.floatChannelData?[0] else {
                throw SpeechError.audio("Cannot read audio samples")
            }
            samples.append(
                contentsOf: UnsafeBufferPointer(start: data, count: Int(buffer.frameLength)))
        }
        guard
            file.fileFormat.streamDescription.pointee.mFormatID != kAudioFormatLinearPCM
                || samples.count == length
        else { throw SpeechError.audio("Incomplete recording") }
        return samples
    }
}
