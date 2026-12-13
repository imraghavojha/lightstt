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
    static func trial(_ hz: Int, _ channels: Int, _ pattern: [Int], _ silent: Bool) -> [Int] {
        let format = AVAudioFormat(
            standardFormatWithSampleRate: Double(hz), channels: UInt32(channels))!
        let stream = MicrophoneStream(format)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: UInt32(pattern.max()!))!
        let planes = buffer.floatChannelData!
        var pcm = [Float]()
        var offset = 0
        var packet = 0
        while offset < hz * 2 {
            let n = min(pattern[packet % pattern.count], hz * 2 - offset)
            buffer.frameLength = UInt32(n)
            for i in 0..<n {
                planes[0][i] = silent ? 0 : amplitude(((offset + i) * marks) / (hz * 2))
            }
            for c in 1..<channels { planes[c].update(from: planes[0], count: n) }
            _ = stream.receive(buffer, into: &pcm)
            offset += n
            packet += 1
        }
        let before = pcm.count
        stream.finish(into: &pcm)
        let receipt = pcm
        stream.finish(into: &pcm)
        let late = stream.receive(buffer, into: &pcm)
        precondition(pcm == receipt && late == nil)
        return [
            pcm.count - total, faults(pcm, silent: silent), stream.failed ? 1 : 0, packet,
            total - before,
        ]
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
        let patterns = [
            [80], [128], [512], [1023], [1024], [1025], [2048], [4096], [4800], [16384],
            [1, 5, 7, 3, 80, 131, 191, 647, 1, 1037, 17, 807, 11, 13],
            [2048, 1, 8192, 400, 960, 13, 49, 4800, 113, 17],
            [
                1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 8, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096,
                8192, 16384,
            ],
            [32768, 1025, 16383, 4851, 7, 8, 96, 1],
        ]
        var failed = 0
        var done = 0
        for rate in [
            8000, 11025, 12000, 16000, 22050, 24000, 32000, 44100, 48000, 64000, 88200, 96000,
            176400, 192000,
        ] {
            var errors = 0
            var worst = 0
            for channels in [1, 2] {
                for (i, pattern) in patterns.enumerated() {
                    for silent in [false, true] {
                        let row = autoreleasepool { trial(rate, channels, pattern, silent) }
                        done += 1
                        worst = max(worst, abs(row[4]))
                        if row.prefix(3).contains(where: { $0 != 0 }) {
                            errors += 1
                            print("LAB drain.fault", [rate, channels, i, silent ? 1 : 0] + row)
                        }
                    }
                }
            }
            failed += errors
            print("LAB drain.rate", [rate, patterns.count * 4, errors, worst])
            fflush(stdout)
        }
        print("LAB drain.all", [done, failed])
        if failed > 0 { exit(1) }
    }
}
