import AVFoundation
import Foundation

public enum AudioFileReader {
    public static func read(_ url: URL) throws -> [Float] {
        if url.pathExtension.lowercased() == "wav", let samples = try readRecording(url) {
            return samples
        }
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

    /// Only the exact little-endian IEEE Float WAVE layout written by LightTTS
    /// can take this path. Files with other chunks go to AVAudioFile.
    private static let recordingFormat: [UInt8] = [
        87, 65, 86, 69, 102, 109, 116, 32, 16, 0, 0, 0, 3, 0, 1, 0,
        128, 62, 0, 0, 0, 250, 0, 0, 4, 0, 32, 0, 100, 97, 116, 97,
    ]

    private static func readRecording(_ url: URL) throws -> [Float]? {
        #if _endian(little)
            let file = try FileHandle(forReadingFrom: url)
            defer { try? file.close() }
            guard let header = try file.read(upToCount: 44), header.count == 44,
                header.prefix(4).elementsEqual("RIFF".utf8),
                header[8..<40].elementsEqual(recordingFormat)
            else { return nil }
            func size(at offset: Int) -> Int {
                header.withUnsafeBytes {
                    Int($0.loadUnaligned(fromByteOffset: offset, as: UInt32.self))
                }
            }
            let bytes = size(at: 40)
            guard size(at: 4) == bytes + 36 else { return nil }
            let end = try file.seekToEnd()
            guard bytes.isMultiple(of: 4), end >= bytes + 44 else {
                throw SpeechError.audio("Incomplete recording")
            }
            guard end == bytes + 44 else { return nil }
            let frames = bytes / 4
            guard frames > 0 else { return [] }
            return try [Float](unsafeUninitializedCapacity: frames) { storage, count in
                let dest = UnsafeMutableRawPointer(storage.baseAddress!)
                var offset = 0
                while offset < bytes {
                    try Task.checkCancellation()
                    let n = pread(
                        file.fileDescriptor, dest.advanced(by: offset),
                        min(bytes - offset, 1_048_576), off_t(offset + 44))
                    if n < 0 && errno == EINTR { continue }
                    guard n > 0 else { throw SpeechError.audio("Incomplete recording") }
                    offset += n
                }
                count = frames
            }
        #else
            return nil
        #endif
    }

    /// Native mono input is already in the inference format.
    /// Avoid a second full-take buffer, resampling and converter tail padding.
    private static func readMono(_ file: AVAudioFile) throws -> [Float] {
        let length = file.length
        guard length > 0 else { return [] }
        let frames = AVAudioFrameCount(min(16_384, length))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frames)
        else { throw SpeechError.audio("Cannot allocate audio buffer") }
        var samples = [Float]()
        samples.reserveCapacity(min(Int(length), 16_000 * 60 * 30))
        while samples.count < length {
            try Task.checkCancellation()
            let requested = min(Int(frames), Int(length) - samples.count)
            try file.read(into: buffer, frameCount: AVAudioFrameCount(requested))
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
