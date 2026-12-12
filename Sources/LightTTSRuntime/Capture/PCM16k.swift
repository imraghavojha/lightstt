import Foundation

/// Immutable mono Float32 audio. History and the helper can borrow a
/// recording concurrently, even after the capture driver is gone.
public struct PCM16k: Equatable, Sendable {
    public static let sampleRate = 16_000

    private enum Storage: Sendable {
        case array([Float])
        case region(Data)
        case zeroFill(Int)
    }
    private let storage: Storage
    public var count: Int {
        switch storage {
        case .zeroFill(let frames): return frames
        case .array(let array): return array.count
        case .region(let bytes): return bytes.count / MemoryLayout<Float>.stride
        }
    }
    public var isEmpty: Bool { count == 0 }
    /// Materialize a Swift array only for clients that require a mutable copy.
    public var samples: [Float] {
        if case .array(let array) = storage { return array }
        return withSamples { Array($0) }
    }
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
    public init?(nativeFloats bytes: Data) {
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
    }

    public func withSamples<T>(_ use: (UnsafeBufferPointer<Float>) throws -> T) rethrows -> T {
        switch storage {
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
        return a.withSamples { x in b.withSamples { x.elementsEqual($0) } }
    }
}
