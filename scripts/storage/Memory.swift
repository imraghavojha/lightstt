import Foundation
#if canImport(Darwin)
    import Darwin
#else
    import Glibc
#endif

@inline(never)
func append(_ target: CaptureStorage, _ data: [Float]) {
    data.withUnsafeBufferPointer { target.append(contentsOf: $0) }
}

@main
enum Memory {
    static func same(_ recording: PCM16k, _ expected: [Float]) {
        precondition(recording.count == expected.count)
        recording.withSamples { samples in
            let bytes = UnsafeRawBufferPointer(samples)
            precondition(expected.withUnsafeBytes { bytes.elementsEqual($0) })
        }
    }
    static func checkSilence() {
        let days = PCM16k(positiveZeroFrames: 2 * 24 * 3600 * 16000)
        precondition(days == days && days.isSilent && !days.containsSignal)
        var trials = 0
        for length in [1, 2, 3, 31, 32, 171, 512, 1024, 4096, 8193] {
            let zeros = [Float](repeating: 0, count: length)
            for fallback in [false, true] {
                let buffer =
                    fallback
                    ? CaptureStorage(reserve: 256, allocate: { _ in nil })
                    : CaptureStorage(reserve: 256)
                append(buffer, zeros)
                append(buffer, zeros)
                precondition(buffer.capacity == 0 && buffer.count == 2 * length)
                let silent = buffer.take()
                precondition(silent.isZeroFilled && !silent.isEmpty && buffer.take().isEmpty)
                same(silent, zeros + zeros)
                precondition(silent.samples == zeros + zeros)
                let value = PCM16k(samples: zeros + zeros)
                precondition(value == silent && silent == value)
                for bits: UInt32 in [1, 0x80000000, 0x3f800000, 0x7fc00001] {
                    for position in [0, length / 2, length - 1] {
                        var changed = zeros
                        changed[position] = Float(bitPattern: bits)
                        append(buffer, zeros)
                        append(buffer, changed)
                        append(buffer, zeros)
                        let original = buffer.take()
                        precondition(!original.isZeroFilled)
                        let observed = changed[position]
                        precondition(
                            original.containsSignal == (observed.isFinite && observed != 0))
                        same(original, zeros + changed + zeros)
                        trials += 1
                    }
                }
            }
        }
        for bad in [-1, 0, 63, 64, Int.max] {
            let bytes = Data(repeating: 0, count: 256)
            let invalid = PCM16k(nativeFloats: bytes, signalAt: bad)!
            precondition(!invalid.containsSignal && invalid.isSilent)
        }
        for n in 0..<480 {
            var calls = 0
            let storage = CaptureStorage(
                reserve: 1 + n % 17,
                allocate: { size in
                    calls += 1
                    if calls == n % 7 { return nil }
                    let ptr = mmap(nil, size, PROT_READ | PROT_WRITE, MAP_ANON | MAP_PRIVATE, -1, 0)
                    return ptr == MAP_FAILED ? nil : ptr
                })
            var expected: [Float] = []
            for i in 0..<24 {
                var block = [Float](repeating: 0, count: 1 + (n * 199 + i * 13) % 3072)
                if (n + i).isMultiple(of: 6) {
                    block[block.count - 1] = Float(i % 2 == 0 ? 0.1 : 0.3)
                }
                if (n + 3 * i).isMultiple(of: 19) { block[0] = -Float.zero }
                append(storage, block)
                expected += block
            }
            same(storage.take(), expected)
        }
        print("PASS 480 mixed positive zero runs over growth and allocation failure")
        print("PASS positive zero runs and \(trials) nonempty tails including map failure")
    }
    static func check() {
        checkSilence()
        var state: UInt64 = 93
        func pick(_ ceiling: Int) -> Int {
            state = state &* 6364136223846793005 &+ 1
            return Int(state >> 32) % ceiling
        }
        var retained: [(PCM16k, [Float])] = []
        var growth = 0
        var failed = 0
        for n in 0..<2400 {
            let limit = n % 7
            var calls = 0
            let storage = CaptureStorage(
                reserve: 1 + pick(4096),
                allocate: { size in
                    calls += 1
                    if calls > 1 { growth += 1 }
                    if calls == limit {
                        failed += 1
                        return nil
                    }
                    let ptr = mmap(nil, size, PROT_READ | PROT_WRITE, MAP_ANON | MAP_PRIVATE, -1, 0)
                    precondition(ptr != MAP_FAILED)
                    return ptr
                })
            var expected: [Float] = []
            for i in 0..<(n % 27) {
                let count = n < 128 ? (i == 0 ? n : 0) : pick(1024)
                let values = (0..<count).map { _ in Float(bitPattern: UInt32(pick(Int(UInt32.max))))
                }
                append(storage, values)
                expected.append(contentsOf: values)
                precondition(storage.count == expected.count)
            }
            let first = storage.take()
            precondition(storage.count == 0 && storage.capacity == 0 && storage.take().isEmpty)
            append(storage, [-0.5, 0, 0.5])
            same(storage.take(), [-0.5, 0, 0.5])
            same(first, expected)
            retained.append((first, expected))
            if retained.count > 11 {
                let item = retained.removeFirst()
                same(item.0, item.1)
            }
        }
        for (pcm, data) in retained { same(pcm, data) }
        precondition(failed > 500 && growth > 500)
        for n in 0..<256 {
            let bytes = Data(repeating: 91, count: n)
            precondition((PCM16k(nativeFloats: bytes) != nil) == (n % 4 == 0))
        }
        print("LAB storage.correct", [2400, failed, growth])
    }

    @inline(never)
    static func make(mode: Int, n: Int, phase: Float) -> PCM16k {
        let storage = CaptureStorage()
        var a: [Float] = []
        if mode == 1 { a.reserveCapacity(4096 * 16_000) }
        let chunk = (0..<171).map { Float($0) + phase }
        var offset = 0
        while offset < n {
            let frames = min(n - offset, offset % 512 == 0 ? 170 : 171)
            chunk.withUnsafeBufferPointer { p in
                let block = UnsafeBufferPointer(start: p.baseAddress!, count: frames)
                if mode == 2 {
                    storage.append(contentsOf: block)
                } else {
                    a.append(contentsOf: block)
                }
            }
            offset += frames
        }
        return mode == 2 ? storage.take() : PCM16k(samples: a)
    }

    @inline(never)
    static func run(_ mode: Int, _ count: Int, _ seconds: Int) {
        var checked = 0
        var elapsed = 0
        var total = 0
        for i in 0..<count {
            let n = 16_000 * (seconds == 0 ? i * 19 % 45 + 1 : seconds)
            let start = DispatchTime.now().uptimeNanoseconds
            let offset = Float(i % 32)
            let audio = make(mode: mode, n: n, phase: offset)
            elapsed += Int(DispatchTime.now().uptimeNanoseconds - start)
            precondition(audio.count == n)
            audio.withSamples { samples in
                for j in 0..<samples.count {
                    let expected = offset + Float((j % 512) < 170 ? j % 512 : (j % 512 + 1) % 171)
                    precondition(samples[j] == expected)
                    checked += 1
                }
            }
            total += audio.count
            if i + 1 == count {
                withExtendedLifetime(audio) { event(1, [checked, elapsed / 1000, total]) }
            }
        }
    }
    static func event(_ stage: Int, _ values: [Int] = []) {
        print("LAB storage", [stage] + values)
        fflush(stdout)
        precondition(getchar() == 48 + Int32(stage))
    }
    static func main() {
        let args = CommandLine.arguments
        if args.count == 1 {
            check()
            return
        }
        let mode = Int(args[1])!
        event(0)
        run(mode, Int(args[2])!, Int(args[3])!)
        event(2)
    }
}
