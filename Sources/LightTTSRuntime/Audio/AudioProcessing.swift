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
        var result = [Float](repeating: 0, count: bins)
        powers(
            samples, count: bins,
            range: { bin in
                let start = bin * samples.count / bins
                let end = max(start + 1, (bin + 1) * samples.count / bins)
                return start..<end
            }
        ) { index, _, power in
            result[index] = min(1, sqrt(power) * 8)
        }
        return result
    }

    /// A sum of squares is an ordered Float reduction. Process *independent*
    /// windows together so each one keeps the same rounding, thresholds and
    /// gain used by older recordings, including a short final window.
    private static func powers(
        _ input: UnsafeBufferPointer<Float>, count: Int, range: (Int) -> Range<Int>,
        visit: (Int, Range<Int>, Float) -> Void
    ) {
        func emit(_ slot: Int, _ span: Range<Int>, _ n: Int, _ partial: Float) {
            var sum = partial
            for i in (span.lowerBound + n)..<span.upperBound {
                let v = input[i]
                sum += v * v
            }
            visit(slot, span, sum / Float(span.count))
        }
        var slot = 0
        while slot + 4 <= count {
            let a = range(slot)
            let b = range(slot + 1)
            let c = range(slot + 2)
            let d = range(slot + 3)
            let n = min(a.count, b.count, c.count, d.count)
            var p: Float = 0
            var q: Float = 0
            var r: Float = 0
            var s: Float = 0
            for i in 0..<n {
                let x = input[a.lowerBound + i]
                let y = input[b.lowerBound + i]
                let z = input[c.lowerBound + i]
                let w = input[d.lowerBound + i]
                p += x * x
                q += y * y
                r += z * z
                s += w * w
            }
            emit(slot, a, n, p)
            emit(slot + 1, b, n, q)
            emit(slot + 2, c, n, r)
            emit(slot + 3, d, n, s)
            slot += 4
        }
        while slot < count {
            emit(slot, range(slot), 0, 0)
            slot += 1
        }
    }
    /// Merge overlapping padded speech frames in sample coordinates. History
    /// playback and the optional silence filter must use exactly the same cuts.
    private static func speechRanges(_ samples: UnsafeBufferPointer<Float>) -> [Range<Int>] {
        let size = 320
        let padding = 10 * size
        var ranges = [Range<Int>]()
        var current: Range<Int>?
        powers(
            samples, count: (samples.count + size - 1) / size,
            range: {
                ($0 * size)..<min(($0 + 1) * size, samples.count)
            }
        ) { _, span, energy in
            guard energy > 0.0001 else { return }
            let lower = max(0, span.lowerBound - padding)
            let upper = min(samples.count, span.upperBound + padding)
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
        result.withUnsafeMutableBufferPointer { output in
            let count = output.count
            powers(
                UnsafeBufferPointer(output), count: (count + frameSize - 1) / frameSize,
                range: {
                    ($0 * frameSize)..<min(($0 + 1) * frameSize, count)
                }
            ) { _, span, power in
                let gain = min(4, 0.12 / max(sqrt(power), 0.01))
                for index in span {
                    output[index] = max(-1, min(1, output[index] * gain))
                }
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
