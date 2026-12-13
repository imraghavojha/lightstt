import Foundation
import CoreAudio
import LightTTSRuntime

// Test only. Record the 16 kHz mono synthetic packets in callback order,
// before the ring publishes them. Compare only after the packet gate closes.
final class SourceCheck {
    // One test process, one capture at a time. Include cancels in the order
    // so the requested and observed backends are checked independently.
    static let compareBackends = ProcessInfo.processInfo.environment["PACKET_PAIR"] == "1"
    private static var requests = 0
    static func chooseDirect() -> Bool {
        guard getenv("TEST_UNIT") == nil else { return false }
        guard compareBackends else { return true }
        defer { requests += 1 }
        return requests % 4 == 0 || requests % 4 == 3
    }

    private var lastEntry: UInt64 = 0
    private var lastExit: UInt64 = 0
    private var longestWork: UInt64 = 0
    private var longestOutside: UInt64 = 0
    private var gapPriorWork: UInt64 = 0
    private var gapOutside: UInt64 = 0
    private var gapWork: UInt64 = 0
    private var firstWork: UInt64 = 0

    // Only touch these fields inside the producer's existing writer gate.
    // This interval includes input copy / AudioUnitRender, not the later
    // dispatch notification or the return from Core Audio's trampoline.
    func consumed(_ start: UInt64, before: Int) {
        let end = mach_absolute_time()
        let work = end - start
        if lastExit > 0 {
            longestOutside = max(longestOutside, start - lastExit)
            if gaps > before {
                gapPriorWork = max(gapPriorWork, lastExit - lastEntry)
                gapOutside = max(gapOutside, start - lastExit)
                gapWork = max(gapWork, work)
            }
        } else {
            firstWork = work
        }
        longestWork = max(longestWork, work)
        lastEntry = start
        lastExit = end
    }
    var jumps: Int { gaps }

    var timings: [Int] {
        let scale = 1_000_000 / AudioGetHostClockFrequency()
        return [firstWork, longestWork, longestOutside, gapPriorWork, gapOutside, gapWork].map {
            Int(Double($0) * scale)
        }
    }

    private let raw = UnsafeMutablePointer<Float>.allocate(capacity: 1100000)
    private var count = 0
    private var packets = 0
    private var expected: Double?
    private var gaps = 0
    private var firstGap = -1
    private var largest = 0
    private var blank = 0
    private var minPacket = Int.max
    private var maxPacket = 0

    init() { raw.initialize(repeating: 0, count: 1100000) }
    deinit { raw.deallocate() }

    func observe(_ ptr: UnsafePointer<Float>, _ frames: UInt32, _ stamp: AudioTimeStamp) {
        let n = Int(frames)
        precondition(n > 0 && n <= 1100000 - count)
        if stamp.mFlags.contains(.sampleTimeValid) {
            if let expected {
                let jump = Int(stamp.mSampleTime - expected)
                if jump != 0 {
                    if firstGap == -1 { firstGap = count }
                    gaps += 1
                    largest = max(largest, abs(jump))
                }
            }
            expected = stamp.mSampleTime + Double(n)
        } else {
            blank += 1
            expected = nil
        }
        minPacket = min(n, minPacket)
        maxPacket = max(n, maxPacket)
        (raw + count).update(from: ptr, count: n)
        count += n
        packets += 1
    }

    func compare(_ audio: PCM16k, direct: Bool, gap: Int) {
        let words = try! Data(
            contentsOf: URL(fileURLWithPath: ProcessInfo.processInfo.environment["SUSTAINED_PCM"]!))
        let report = words.withUnsafeBytes { source -> [Int] in
            let fixture = source.bindMemory(to: Float.self)
            let first = (0..<fixture.count).first { fixture[$0] != 0 }!
            let last = (0..<fixture.count).last { fixture[$0] != 0 }!
            let head = (0..<count).first { raw[$0] != 0 } ?? 0
            let tail = (0..<count).last { raw[$0] != 0 } ?? 0
            let start = head - first
            let delta = tail - (start + last)
            var run = 0
            if start >= 0 {
                while run < fixture.count && run + start < count && raw[run + start] == fixture[run]
                { run += 1 }
            }
            var suffix = 0
            while suffix <= last && suffix <= tail && fixture[last - suffix] == raw[tail - suffix] {
                suffix += 1
            }
            var zeros = 0
            if start >= 0 && run < fixture.count {
                while start + run + zeros < count && raw[start + run + zeros] == 0 { zeros += 1 }
            }
            return [start, delta, start + run, zeros, suffix, fixture.count]
        }
        let exact = audio.withSamples { input in
            count == input.count && count > 0 && memcmp(raw, input.baseAddress!, count * 4) == 0
        }
        let values =
            [
                direct ? 1 : 0, packets, count, minPacket, maxPacket, blank, gaps, largest,
                firstGap, gap, exact ? 1 : 0,
            ] + report
        if ProcessInfo.processInfo.environment["SOAK_SOURCE"] == "1" {
            FileHandle.standardError.write(Data("\nPACKET \(values + timings)\n".utf8))
            return
        }
        print("LAB source", values)
        fflush(stdout)
    }
}
