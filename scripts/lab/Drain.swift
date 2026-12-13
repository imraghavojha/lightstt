import AVFoundation

/// Independent duration and polarity oracle. No output unit, audio file or player.
/// Exactly two seconds of input. Even when a packet is shorter than the filter
/// delay, all 80 center samples per second should have the correct sign.
@main enum Drain {
    static let total = 32_000
    static let marks = 160
    static let span = total / marks
    static func amplitude(_ marker: Int) -> Float {
        var bits = UInt64(marker) &+ 123
        bits = ((bits ^ bits >> 13) &* 0xbf58_476d_1ce4_e5b9)
        bits = ((bits ^ bits >> 17) &* 0x94d0_49bb_1331_11eb)
        return bits >> 63 == 0 ? -0.35 : 0.35
    }
    // Verify signal order, both ends, shifts, nonfinite samples and exact silence.
    static func faults(_ pcm: [Float], silent: Bool) -> Int {
        guard pcm.allSatisfy(\.isFinite) else { return marks }
        if silent { return pcm.contains(where: { $0 != 0 }) ? marks : 0 }
        var bad = 0
        for tick in 0..<marks {
            let middle = tick * span + span / 2
            let desired = amplitude(tick)
            if pcm.count < middle + 10
                || (middle - 10..<middle + 10).contains(where: { pcm[$0] * desired <= 0.01 })
            {
                bad += 1
            }
        }
        return bad
    }
    enum Supply { case reused, distinct, scrubbed }
    static func run(_ hz: Int, _ channels: Int, _ pattern: [Int], _ signal: Int, _ kind: Supply)
        -> ([Int], [Float], [Int])
    {
        let format = AVAudioFormat(
            standardFormatWithSampleRate: Double(hz), channels: UInt32(channels))!
        let reference = kind == .distinct
        let stream = reference ? nil : MicrophoneStream(format)!
        let frozen = reference ? FrozenStream(format)! : nil
        func offer(_ input: AVAudioPCMBuffer, _ into: inout [Float]) -> Float? {
            if let frozen { return frozen.receive(input, into: &into) }
            return stream!.receive(input, into: &into)
        }
        func finish(_ into: inout [Float]) {
            if let frozen { frozen.finish(into: &into) } else { stream!.finish(into: &into) }
        }
        let storage = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: UInt32(pattern.max()!))!
        var held = [AVAudioPCMBuffer]()
        defer { withExtendedLifetime(held) {} }
        var pcm = [Float]()
        var offset = 0
        var packet = 0
        var meter = [Int]()
        while offset < hz * 2 {
            let n = min(pattern[packet % pattern.count], hz * 2 - offset)
            let buffer: AVAudioPCMBuffer
            if kind == .distinct {
                buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: UInt32(n))!
                held.append(buffer)
            } else {
                buffer = storage
            }
            let planes = buffer.floatChannelData!
            buffer.frameLength = UInt32(n)
            for i in 0..<n {
                let jitter = Float(((offset + i) * 37) % 311 - 155) / 8192
                let value = amplitude(((offset + i) * marks) / (hz * 2))
                switch signal {
                case 0: planes[0][i] = value
                case 1: planes[0][i] = 0
                default: planes[0][i] = 0.25 * (value + jitter)
                }
            }
            for c in 1..<channels { planes[c].update(from: planes[0], count: n) }
            let level = offer(buffer, &pcm)
            meter.append(level.map { Int($0.bitPattern) } ?? -1)
            meter.append(pcm.count)
            if kind == .scrubbed {
                for c in 0..<channels { planes[c].update(repeating: 0.9, count: n) }
            }
            offset += n
            packet += 1
        }
        let before = pcm.count
        finish(&pcm)
        let receipt = pcm
        finish(&pcm)
        let late = offer(storage, &pcm)
        precondition(pcm == receipt && late == nil)
        return (
            [
                pcm.count - total, faults(pcm, silent: signal == 1),
                (frozen?.failed ?? stream!.failed) ? 1 : 0, packet,
                total - before,
            ], pcm, meter
        )
    }
    static func trial(_ hz: Int, _ channels: Int, _ pattern: [Int], _ signal: Int) -> [Int] {
        let (stats, used, ticks) = run(hz, channels, pattern, signal, .reused)
        let (reference, fresh, frozen) = run(hz, channels, pattern, signal, .distinct)
        let (poisoned, invalidated, last) = run(hz, channels, pattern, signal, .scrubbed)
        let checks = [
            reference.prefix(3).contains { $0 != 0 },
            stats.prefix(3).contains { $0 != 0 } || poisoned.prefix(3).contains { $0 != 0 },
            !used.elementsEqual(fresh, by: { $0.bitPattern == $1.bitPattern }),
            !invalidated.elementsEqual(fresh, by: { $0.bitPattern == $1.bitPattern }),
            ticks != frozen || last != frozen,
            reference != stats || poisoned != stats,
        ]
        return checks.map { $0 ? 1 : 0 }
    }
    static func main() {
        let proof = (0..<total).map { amplitude($0 / span) }
        precondition(faults(proof, silent: false) == 0)
        var swapped = proof
        swapped.replaceSubrange(0..<span, with: proof[0..<span].map { -$0 })
        precondition(faults(swapped, silent: false) == 1)
        precondition(faults(Array(proof[span...]) + Array(proof.prefix(span)), silent: false) > 32)
        precondition(faults(Array(proof.dropLast(span)), silent: false) > 0)
        precondition(
            faults(
                Array(proof.dropLast(span)) + Array(proof.suffix(span)).map { -$0 }, silent: false)
                == 1)
        precondition(faults(proof, silent: true) > 0)
        var patterns = [
            [80], [128], [512], [1023], [1024], [1025], [2048], [4096], [4800], [16384], [1536],
            [3072], [4095], [7680], [960], [2113], [2880], [1408],
            [1, 5, 7, 3, 80, 131, 191, 647, 1, 1037, 17, 807, 11, 13],
            [2048, 1, 8192, 400, 960, 13, 49, 4800, 113, 17],
            [
                1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 8, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096,
                8192, 16384,
            ],
            [32768, 1025, 16383, 4851, 7, 8, 96, 1],
        ]
        var seed: UInt64 = 4321
        for _ in 0..<10 {
            var varied = [Int]()
            for _ in 0..<72 {
                seed = seed &* 6364136223846793005 &+ 1
                varied.append(Int((seed >> 17) % 8179) + 1)
            }
            patterns.append(varied)
        }
        var failed = 0
        var sums = [Int](repeating: 0, count: 6)
        var done = 0
        for rate in [
            8000, 11025, 12000, 16000, 22050, 24000, 32000, 44100, 48000, 64000, 88200, 96000,
            176400, 192000,
        ] {
            var errors = 0
            var block = [Int](repeating: 0, count: 6)
            for channels in [1, 2] {
                for (i, pattern) in patterns.enumerated() {
                    for signal in 0...2 {
                        let row = autoreleasepool { trial(rate, channels, pattern, signal) }
                        done += 1
                        for i in row.indices {
                            block[i] += row[i]
                            sums[i] += row[i]
                        }
                        if row.contains(1) {
                            errors += 1
                            if errors <= 2 {
                                print("LAB drain.fault", [rate, channels, i, signal] + row)
                            }
                        }
                    }
                }
            }
            failed += errors
            print("LAB drain.rate", [rate, patterns.count * 6, errors] + block)
            fflush(stdout)
        }
        print("LAB drain.all", [done, failed] + sums)
        if failed > 0 { exit(1) }
    }
}
