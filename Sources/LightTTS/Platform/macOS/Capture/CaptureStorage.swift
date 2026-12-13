import Foundation
#if canImport(LightTTSRuntime)
    import LightTTSRuntime
#endif
#if canImport(Darwin)
    import Darwin
#else
    import Glibc
#endif

/// Single writer on the converter queue. Reserve address space only after
/// the first callback, fault in pages as audio arrives and unmap them when
/// *both* the helper and the archive finish. Never map a file or audio device.
final class CaptureStorage {
    /// Returns zero-initialized, page-aligned anonymous storage or nil.
    typealias Allocate = (Int) -> UnsafeMutableRawPointer?
    private let reserve: Int
    private let allocate: Allocate
    private var start: UnsafeMutableRawPointer?
    private var signal: Int?
    private(set) var capacity = 0
    private(set) var count = 0
    private var fallback: [Float]?
    private static let width = MemoryLayout<Float>.stride

    private static func map(_ bytes: Int) -> UnsafeMutableRawPointer? {
        let region = mmap(nil, bytes, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0)
        return region == MAP_FAILED ? nil : region
    }

    init(reserve: Int = 4096 * PCM16k.sampleRate, allocate: @escaping Allocate = CaptureStorage.map)
    {
        precondition(reserve > 0)
        self.reserve = reserve
        self.allocate = allocate
    }
    deinit { if let start { munmap(start, capacity * Self.width) } }

    func append(contentsOf chunk: UnsafeBufferPointer<Float>) {
        guard let data = chunk.baseAddress, !chunk.isEmpty else { return }
        let next = count + chunk.count
        // Unused anonymous pages already read as zero. Keep only the length
        // of a run that fits. Comparing adjacent words after checking
        // the first one preserves negative zero and even subnormal samples.
        if data.pointee.bitPattern == 0, fallback == nil, start == nil || next <= capacity,
            chunk.count == 1 || memcmp(data, data + 1, (chunk.count - 1) * Self.width) == 0
        {
            count = next
            return
        }
        if signal == nil, let index = chunk.firstIndex(where: { $0.isFinite && $0 != 0 }) {
            signal = count + index
        }
        if fallback == nil && next > capacity {
            let size = max(next, max(reserve, capacity * 2))
            let previous = start
            let previousSize = capacity * Self.width
            if let memory = allocate(size * Self.width) {
                if let previous { memcpy(memory, previous, count * Self.width) }
                start = memory
                capacity = size
            } else {
                // An address-space reservation failure is not an audio error.
                // Fall back to incremental array growth with the original prefix.
                fallback = previous == nil ? [Float](repeating: 0, count: count) : []
                if let previous {
                    let data = previous.assumingMemoryBound(to: Float.self)
                    fallback!.append(contentsOf: UnsafeBufferPointer(start: data, count: count))
                }
                start = nil
                capacity = 0
            }
            if let previous { munmap(previous, previousSize) }
        }
        if let start {
            memcpy(start.advanced(by: count * Self.width), data, chunk.count * Self.width)
        } else {
            fallback!.append(contentsOf: chunk)
        }
        count = next
    }

    func take() -> PCM16k {
        defer {
            start = nil
            fallback = nil
            signal = nil
            count = 0
            capacity = 0
        }
        guard let start else {
            if let fallback { return PCM16k(samples: fallback) }
            return count > 0 ? PCM16k(positiveZeroFrames: count) : PCM16k(samples: [])
        }
        let bytes = count * Self.width
        let mapped = capacity * Self.width
        let page = Int(getpagesize())
        let used = (bytes + page - 1) / page * page
        var length = mapped
        if mapped > used && munmap(start.advanced(by: used), mapped - used) == 0 { length = used }
        let size = length
        #if LIGHTTTS_EXERCISE
            FixtureOwnership.shared.mapped()
        #endif
        let value = Data(
            bytesNoCopy: start, count: bytes,
            deallocator: .custom { ptr, _ in
                #if LIGHTTTS_EXERCISE
                    precondition(munmap(ptr, size) == 0)
                    FixtureOwnership.shared.unmapped()
                #else
                    munmap(ptr, size)
                #endif
            })
        // Every append above uses a whole number of native Float frames.
        return PCM16k(nativeFloats: value, signalAt: signal)!
    }
}
