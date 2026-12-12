import Foundation

/// A bounded, repeatable presentation of a recording. The count is known
/// before publishing a helper request. Buffers are valid only in the callback.
protocol PCMChunks: AnyObject, Sendable {
    var count: Int { get }
    func read(_ accept: (UnsafeBufferPointer<Float>) throws -> Void) rethrows
}

/// Immutable mono Float32 audio. History and the helper can borrow a
/// recording concurrently, even after the capture driver is gone.
public struct PCM16k: Equatable, Sendable {
    public static let sampleRate = 16_000

    private enum Storage: Sendable {
        case array([Float])
        case region(Data)
        case zeroFill(Int)
        case edited(any PCMChunks)
    }
    private let storage: Storage
    private var nonzero = false

    /// One observed finite, nonzero sample suffices. Never skip a check
    /// just because the caller supplied an offset.
    public var containsSignal: Bool {
        if isZeroFilled { return false }
        return nonzero || withSamples { $0.contains { $0.isFinite && $0 != 0 } }
    }

    var isSilent: Bool {
        if isZeroFilled { return true }
        return !nonzero && !isEmpty && withSamples { $0.allSatisfy { $0 == 0 } }
    }

    public var count: Int {
        switch storage {
        case .edited(let stream): return stream.count
        case .zeroFill(let frames): return frames
        case .array(let array): return array.count
        case .region(let bytes): return bytes.count / MemoryLayout<Float>.stride
        }
    }
    public var isEmpty: Bool { count == 0 }
    /// Materialize a Swift array only for clients that require a mutable copy.
    public var samples: [Float] {
        if case .array(let array) = storage { return array }
        if case .zeroFill(let frames) = storage { return [Float](repeating: 0, count: frames) }
        return withSamples { Array($0) }
    }
    init(edited: any PCMChunks) { storage = .edited(edited) }
    public init(samples: [Float]) { storage = .array(samples) }

    /// Only this representation guarantees a nonempty run of positive
    /// zeroes. An array or region may contain silence too and needs checking.
    public var isZeroFilled: Bool {
        if case .zeroFill = storage { return true }
        return false
    }

    public init(positiveZeroFrames frames: Int) {
        precondition(frames > 0 && frames <= Int.max / MemoryLayout<Float>.stride)
        storage = .zeroFill(frames)
    }

    /// The native capture queue relinquishes the only writeable view before
    /// publishing this buffer. Small inline values are copied to aligned storage.
    public init?(nativeFloats bytes: Data, signalAt frame: Int? = nil) {
        let stride = MemoryLayout<Float>.stride
        guard bytes.count % stride == 0 else { return nil }
        if bytes.count < 32
            || bytes.withUnsafeBytes({
                Int(bitPattern: $0.baseAddress) % MemoryLayout<Float>.alignment != 0
            })
        {
            var array = [Float](repeating: 0, count: bytes.count / stride)
            _ = array.withUnsafeMutableBytes { bytes.copyBytes(to: $0) }
            storage = .array(array)
        } else {
            storage = .region(bytes)
        }
        if let frame, frame >= 0, frame < count {
            let sample = withSamples { $0[frame] }
            nonzero = sample.isFinite && sample != 0
        }
    }

    /// The helper transfer accepts a sequence of chunks. Callers that
    /// need a contiguous result may still use withSamples.
    public func readChunks(_ accept: (UnsafeBufferPointer<Float>) throws -> Void) rethrows {
        if case .edited(let stream) = storage { return try stream.read(accept) }
        if case .zeroFill(let frames) = storage {
            let batch = [Float](repeating: 0, count: min(frames, 4 * PCM16k.sampleRate))
            return try batch.withUnsafeBufferPointer { zeroes in
                var remaining = frames
                while remaining > 0 {
                    let count = min(remaining, zeroes.count)
                    try accept(UnsafeBufferPointer(rebasing: zeroes[..<count]))
                    remaining -= count
                }
            }
        }
        try withSamples(accept)
    }

    public func withSamples<T>(_ use: (UnsafeBufferPointer<Float>) throws -> T) rethrows -> T {
        switch storage {
        case .edited(let stream):
            var result = [Float]()
            result.reserveCapacity(stream.count)
            stream.read { result.append(contentsOf: $0) }
            precondition(result.count == stream.count)
            return try result.withUnsafeBufferPointer(use)
        case .zeroFill(let frames):
            // A caller that actually needs the samples gets every original
            // byte. Normal silent-input handling needs only the frame count.
            return try [Float](repeating: 0, count: frames).withUnsafeBufferPointer(use)
        case .array(let array): return try array.withUnsafeBufferPointer(use)
        case .region(let bytes):
            return try bytes.withUnsafeBytes { raw in
                try use(raw.bindMemory(to: Float.self))
            }
        }
    }

    public static func == (a: PCM16k, b: PCM16k) -> Bool {
        guard a.count == b.count else { return false }
        if a.isZeroFilled { return b.isSilent }
        if b.isZeroFilled { return a.isSilent }
        return a.withSamples { x in b.withSamples { x.elementsEqual($0) } }
    }
}
