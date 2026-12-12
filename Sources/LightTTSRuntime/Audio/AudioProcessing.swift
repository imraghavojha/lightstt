import Foundation

public struct RecordingSegment: Codable, Hashable, Sendable {
    public let start: Double
    public let end: Double

    public init(start: Double, end: Double) {
        self.start = start
        self.end = end
    }
}

public enum AudioProcessing {
    private static let silentInput =
        "Microphone input is silent: check the selected mic / input volume."

    public static func recordingError(samples: PCM16k, duration: TimeInterval, pushToTalk: Bool)
        -> String?
    {
        recordingError(
            empty: samples.isEmpty, silent: samples.isSilent, duration: duration,
            pushToTalk: pushToTalk)
    }

    public static func recordingError(samples: [Float], duration: TimeInterval, pushToTalk: Bool)
        -> String?
    {
        samples.withUnsafeBufferPointer {
            recordingError(samples: $0, duration: duration, pushToTalk: pushToTalk)
        }
    }

    public static func recordingError(
        samples: UnsafeBufferPointer<Float>, duration: TimeInterval, pushToTalk: Bool
    )
        -> String?
    {
        recordingError(
            empty: samples.isEmpty, silent: samples.allSatisfy { $0 == 0 },
            duration: duration, pushToTalk: pushToTalk)
    }

    private static func recordingError(
        empty: Bool, silent: Bool, duration: TimeInterval, pushToTalk: Bool
    ) -> String? {
        if empty {
            return "Microphone delivered no audio. Check the selected input and microphone access."
        }
        if silent {
            return silentInput
        }
        if duration < 0.5 {
            return pushToTalk
                ? "Recording was too short. Hold the push-to-talk shortcut while speaking."
                : "Recording was too short. Speak for at least half a second."
        }
        return nil
    }
    public static func waveform(_ samples: [Float], bins: Int = 48) -> [Float] {
        samples.withUnsafeBufferPointer { waveform($0, bins: bins) }
    }

    public static func waveform(_ samples: UnsafeBufferPointer<Float>, bins: Int = 48) -> [Float] {
        guard !samples.isEmpty, bins > 0 else {
            return []
        }
        return (0..<bins).map { bin in
            let start = bin * samples.count / bins
            let end = max(start + 1, (bin + 1) * samples.count / bins)
            guard start < samples.count else {
                return 0
            }
            let slice = samples[start..<min(end, samples.count)]
            return min(1, sqrt(slice.reduce(Float.zero) { $0 + $1 * $1 } / Float(slice.count)) * 8)
        }
    }
    /// Merge overlapping padded speech frames in sample coordinates. History
    /// playback and the optional silence filter must use exactly the same cuts.
    private static func speechRanges(_ samples: UnsafeBufferPointer<Float>) -> [Range<Int>] {
        let size = 320
        let padding = 10 * size
        var ranges = [Range<Int>]()
        var current: Range<Int>?
        for start in stride(from: 0, to: samples.count, by: size) {
            let end = min(start + size, samples.count)
            let energy =
                samples[start..<end].reduce(Float.zero) { $0 + $1 * $1 } / Float(end - start)
            guard energy > 0.0001 else { continue }
            let lower = max(0, start - padding)
            let upper = min(samples.count, end + padding)
            if let span = current, lower <= span.upperBound {
                current = span.lowerBound..<upper
            } else {
                if let span = current { ranges.append(span) }
                current = lower..<upper
            }
        }
        if let span = current { ranges.append(span) }
        return ranges
    }

    public static func speechSegments(_ samples: [Float]) -> [RecordingSegment] {
        samples.withUnsafeBufferPointer { speechSegments($0) }
    }

    public static func speechSegments(_ samples: UnsafeBufferPointer<Float>) -> [RecordingSegment] {
        speechRanges(samples).map { span in
            RecordingSegment(
                start: Double(span.lowerBound) / 16000,
                end: Double(span.upperBound) / 16000)
        }
    }

    public static func apply(_ samples: [Float], removeSilence: Bool, normalize: Bool) -> [Float] {
        samples.withUnsafeBufferPointer {
            transform($0, removeSilence: removeSilence, normalize: normalize)
        } ?? samples
    }

    /// nil means no edit. The caller retains the same immutable storage.
    public static func transform(
        _ samples: UnsafeBufferPointer<Float>, removeSilence: Bool, normalize: Bool
    ) -> [Float]? {
        guard !samples.isEmpty && (normalize || removeSilence) else { return nil }
        var result: [Float]
        if removeSilence {
            let ranges = speechRanges(samples)
            if ranges.count == 1 && ranges[0] == samples.indices {
                guard normalize else { return nil }
                result = Array(samples)
            } else {
                result = []
                result.reserveCapacity(ranges.reduce(0) { $0 + $1.count })
                for range in ranges { result.append(contentsOf: samples[range]) }
            }
        } else {
            result = Array(samples)
        }
        if normalize { applyGain(&result) }
        return result
    }

    private static func applyGain(_ result: inout [Float]) {
        let frameSize = 16_000
        for start in stride(from: 0, to: result.count, by: frameSize) {
            let end = min(start + frameSize, result.count)
            let rms = sqrt(
                result[start..<end].reduce(Float.zero) { $0 + $1 * $1 } / Float(end - start))
            let gain = min(4, 0.12 / max(rms, 0.01))
            for index in start..<end {
                result[index] = max(-1, min(1, result[index] * gain))
            }
        }
    }

    /// Retain the original recording through the transfer. Never duplicate a
    /// long take just to present edited samples to the inference client.
    public static func prepare(
        _ source: PCM16k, removeSilence: Bool, normalize: Bool
    ) -> PCM16k {
        guard (removeSilence || normalize), !source.isEmpty else { return source }
        if source.isZeroFilled { return removeSilence ? PCM16k(samples: []) : source }
        let ranges = removeSilence ? source.withSamples(speechRanges) : [0..<source.count]
        let count = ranges.reduce(0) { $0 + $1.count }
        if count == 0 { return PCM16k(samples: []) }
        if !normalize, count == source.count { return source }
        return PCM16k(edited: Edit(source, ranges: ranges, count: count, normalize: normalize))
    }

    private final class Edit: PCMChunks {
        let source: PCM16k
        let ranges: [Range<Int>]
        let count: Int
        let normalize: Bool

        init(_ source: PCM16k, ranges: [Range<Int>], count: Int, normalize: Bool) {
            self.source = source
            self.ranges = ranges
            self.count = count
            self.normalize = normalize
        }
        func read(_ accept: (UnsafeBufferPointer<Float>) throws -> Void) rethrows {
            try source.withSamples { input in
                if !normalize {
                    for range in ranges { try accept(UnsafeBufferPointer(rebasing: input[range])) }
                    return
                }
                // Gain uses one-second windows AFTER removing silence. Keep
                // a partial window across cuts and leave the final window unpadded.
                let capacity = 4 * PCM16k.sampleRate
                var batch = [Float]()
                batch.reserveCapacity(min(capacity, count))
                for range in ranges {
                    var offset = range.lowerBound
                    while offset < range.upperBound {
                        let end = min(range.upperBound, offset + capacity - batch.count)
                        batch.append(contentsOf: input[offset..<end])
                        offset = end
                        if batch.count == capacity {
                            applyGain(&batch)
                            try batch.withUnsafeBufferPointer(accept)
                            batch.removeAll(keepingCapacity: true)
                        }
                    }
                }
                if !batch.isEmpty {
                    applyGain(&batch)
                    try batch.withUnsafeBufferPointer(accept)
                }
            }
        }
    }
}
