import Foundation
import AVFoundation
import Darwin

/// Measure the cost and validity of coalescing callbacks before conversion.
/// A byte mismatch excludes the optimization, even if output lengths agree.
@main
enum Experiment {
    static func run(rate: Int, channels: Int, size: Int, pattern: Int) -> [Int] {
        let format = AVAudioFormat(
            standardFormatWithSampleRate: Double(rate), channels: UInt32(channels))!
        let a = MicrophoneStream(format)!
        let b = MicrophoneStream(format)!
        let narrow = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!
        let wide = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 20000)!
        var seed = UInt64(channels * rate + pattern)
        var reference = [Float]()
        var grouped = [Float]()
        var next = 0
        let end = rate * 3 + 751
        var narrowTime: UInt64 = 0
        var wideTime: UInt64 = 0
        var differences = 0
        var outputMismatch = 0
        var meters = 0
        var ranges = 0
        var lengths = [Int]()
        var first = [Int]()
        reference.reserveCapacity(51000)
        grouped.reserveCapacity(51000)
        while next < end {
            lengths.removeAll(keepingCapacity: true)
            var frames = 0
            var expected: Float = 0
            var fixed = 0
            repeat {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let k = min(end - next, size == 0 ? 1 + Int(seed >> 32) % 4096 : size)
                narrow.frameLength = UInt32(k)
                for c in 0..<channels {
                    let x = narrow.floatChannelData![c]
                    for i in 0..<k {
                        let t = next + i
                        switch pattern {
                        case 0: x[i] = t % 671 == c ? 0.67 : 0
                        case 1: x[i] = Float(sin(0.0723 * Double(t * (c + 1))) * 0.067)
                        case 2: x[i] = t < 300 || t > end - 4 ? 1 : 0
                        default:
                            seed = seed &* 6364136223846793005 &+ 1442695040888963407
                            x[i] = Float(Int(seed >> 32) % 65536 - 32768) / 500000
                        }
                    }
                    wide.floatChannelData![c].advanced(by: frames).update(from: x, count: k)
                }
                let before = reference.count
                let tic = mach_absolute_time()
                let peak = a.receive(narrow, into: &reference)
                narrowTime += mach_absolute_time() - tic
                fixed += reference.count - before
                let n = reference.count - before
                if first.count < 10 { first.append(n) }
                lengths.append(n)
                expected = max(expected, peak ?? 0)
                frames += k
                next += k
            } while next < end && frames < rate * 60 / 1000 && lengths.count < 128
            let before = grouped.count
            let tic = mach_absolute_time()
            wide.frameLength = UInt32(frames)
            _ = b.receive(wide, into: &grouped)
            wideTime += mach_absolute_time() - tic
            if grouped.count - before != fixed {
                outputMismatch += 1
            } else {
                var hot: Float = 0
                grouped.withUnsafeBufferPointer { samples in
                    var offset = before
                    for length in lengths where length > 0 {
                        let p = MicrophoneStream.meter(samples.baseAddress! + offset, count: length)
                        hot = max(hot, min(1, p * 8))
                        offset += length
                    }
                }
                if hot.bitPattern != expected.bitPattern { meters += 1 }
            }
            ranges += 1
        }
        a.finish(into: &reference)
        b.finish(into: &grouped)
        precondition(!a.failed && !b.failed)
        for (x, y) in zip(reference, grouped) where x.bitPattern != y.bitPattern {
            differences += 1
        }
        return [
            reference.count, grouped.count, differences, outputMismatch, meters, ranges,
            Int(narrowTime), Int(wideTime),
        ] + first
    }

    static func main() {
        var total = 0
        var mismatches = 0
        for rate in [8000, 11025, 16000, 22050, 24000, 32000, 44100, 48000, 88200, 96000, 192000] {
            for ch in 1...2 {
                for size in [0, 63, 128, 160, 256, 480, 512, 768, 960, 1024, 2048] {
                    var stats = Array(repeating: 0, count: 7)
                    var counts = [Int]()
                    for kind in 0..<4 {
                        let row = run(rate: rate, channels: ch, size: size, pattern: kind)
                        stats[0] += 1
                        if row[0] != row[1] { stats[1] += 1 }
                        if row[2] != 0 { stats[2] += 1 }
                        if row[3] != 0 { stats[3] += 1 }
                        if row[4] != 0 { stats[4] += 1 }
                        if row[0] != row[1] || row[2] != 0 || row[3] != 0 || row[4] != 0 {
                            mismatches += 1
                        }
                        stats[5] += row[6]
                        stats[6] += row[7]
                        if kind == 0 { counts = Array(row.dropFirst(8)) }
                    }
                    total += stats[0]
                    print("LAB bulk.callback", [rate, ch, size] + stats + counts)
                }
            }
        }
        print("LAB bulk.summary", [total, mismatches])
        fflush(stdout)
        precondition(total == 968 && mismatches == 0)
    }
}
