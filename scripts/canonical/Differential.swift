import Foundation
import Darwin
import AVFoundation

@main
enum Differential {
    static func run(hz: Int, ch: Int, step: Int, signal: Int, variant: Int) -> [Int] {
        let channels = UInt32(ch)
        let plain = AVAudioFormat(standardFormatWithSampleRate: Double(hz), channels: channels)
        let alt = AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_DiscreteInOrder | channels)
        let format =
            (plain
            ?? alt.map {
                AVAudioFormat(standardFormatWithSampleRate: Double(hz), channelLayout: $0)
            })!
        guard let candidate = MicrophoneStream(format),
            let source = EagerStream(format)
        else { return [-1, -1, -1, -1] }
        let chunk = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!
        var random = UInt64(hz + ch * 719)
        var expected = [Float]()
        var actual = [Float]()
        var done = 0
        var meter = 0
        var counts = 0
        var baseTime: UInt64 = 0
        var candidateTime: UInt64 = 0
        expected.reserveCapacity(34000)
        actual.reserveCapacity(34000)
        while done < 2 * hz {
            random = random &* 6364136223846793005 &+ 1442695040888963407
            let frames = min(2 * hz - done, step == 0 ? Int(random >> 32) % 4096 + 1 : step)
            chunk.frameLength = UInt32(frames)
            for channel in 0..<ch {
                let x = chunk.floatChannelData![channel]
                for i in 0..<frames {
                    let t = i + done
                    switch signal {
                    case 0: x[i] = 0
                    case 1: x[i] = Float(0.4 * sin(Double(t * (channel + 1)) * 0.142) + 0.04)
                    default: x[i] = t % 2503 == channel ? 0.9 : -0.00125 * Float(channel)
                    }
                }
            }
            let b = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
            let before = source.receive(chunk, into: &expected)
            let c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
            let after = candidate.receive(chunk, into: &actual)
            let d = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
            baseTime += c - b
            candidateTime += d - c
            if before?.bitPattern != after?.bitPattern { meter += 1 }
            if expected.count != actual.count { counts += 1 }
            done += frames
        }
        source.finish(into: &expected)
        candidate.finish(into: &actual)
        precondition(!source.failed && expected.count == 32000)
        let mismatches = zip(expected, actual).reduce(0) {
            $0 + ($1.0.bitPattern == $1.1.bitPattern ? 0 : 1)
        }
        return [
            actual.count, mismatches, meter, counts, candidate.failed ? 1 : 0, Int(baseTime / 1000),
            Int(candidateTime / 1000),
        ]
    }
    static func setup(_ hz: Int, _ channels: Int) {
        let format = AVAudioFormat(
            standardFormatWithSampleRate: Double(hz), channels: UInt32(channels))!
        let input = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!
        for channel in 0..<channels {
            input.floatChannelData![channel].update(repeating: 0.03, count: 4096)
        }
        for length in [0, 128, 512, 4096] {
            input.frameLength = UInt32(length)
            for pair in 0..<5 {
                for index in (pair.isMultiple(of: 2) ? [0, 1] : [1, 0]) {
                    let before = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
                    var checksum: UInt64 = 0
                    for _ in 0..<1000 {
                        autoreleasepool {
                            var x = [Float]()
                            if index == 0 {
                                let c = EagerStream(format)!
                                _ = c.receive(input, into: &x)
                                c.finish(into: &x)
                                precondition(!c.failed)
                            } else {
                                let c = MicrophoneStream(format)!
                                _ = c.receive(input, into: &x)
                                c.finish(into: &x)
                                precondition(!c.failed)
                            }
                            checksum &+=
                                UInt64(x.count) &+ UInt64(x.first?.bitPattern ?? 0)
                                &+ UInt64(x.last?.bitPattern ?? 0)
                        }
                    }
                    let cost = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - before
                    print(
                        "LAB canonical.setup",
                        [hz, channels, length, pair, index, Int(cost), Int(checksum)])
                }
            }
        }
    }
    static func main() {
        for (hz, ch) in [(16000, 1), (16000, 2), (48000, 1), (48000, 2)] { setup(hz, ch) }
        let variant = Int(CommandLine.arguments[1])!
        var cases = 0
        var failed = 0
        var native = 0
        var lower = 0
        for hz in [
            8000, 11025, 12000, 16000, 22050, 24000, 32000, 44100, 48000, 88200, 96000, 176400,
            192000,
        ] {
            for ch in [1, 2, 3, 4, 6, 8] {
                var group = 0
                var reasons = [Int](repeating: 0, count: 5)
                for signal in 0..<3 {
                    for step in [0, 64, 128, 256, 441, 480, 512, 1024, 2048, 4096] {
                        autoreleasepool {
                            let v = run(
                                hz: hz, ch: ch, step: step, signal: signal, variant: variant)
                            cases += 1
                            if v.count == 7 {
                                native += v[5]
                                lower += v[6]
                            }
                            if v.count != 7 || v.prefix(5) != [32000, 0, 0, 0, 0][...] {
                                if group < 2 {
                                    print("LAB convert.fault", [variant, hz, ch, step, signal] + v)
                                }
                                failed += 1
                                group += 1
                                for i in 0..<min(5, v.count) where v[i] != (i == 0 ? 32000 : 0) {
                                    reasons[i] += 1
                                }
                            }
                        }
                    }
                }
                print("LAB convert.rates", [variant, hz, ch, group] + reasons)
                fflush(stdout)
            }
        }
        print("LAB convert.verified", [variant, cases, failed, native, lower])
        fflush(stdout)
        if failed > 0 { exit(5) }

        var reopened = 0
        for hz in [8000, 16000, 24000, 44100, 48000] {
            let format = AVAudioFormat(standardFormatWithSampleRate: Double(hz), channels: 1)!
            for count in [64, 512, 4096] {
                let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!
                buffer.frameLength = AVAudioFrameCount(count)
                buffer.floatChannelData![0].update(repeating: 0.25, count: count)
                let stream = MicrophoneStream(format)!
                var pcm: [Float] = []
                stream.finish(into: &pcm)
                let meter = stream.receive(buffer, into: &pcm)
                stream.finish(into: &pcm)
                if meter != nil || !pcm.isEmpty { reopened += 1 }
            }
        }
        print("LAB convert.late", [15, reopened])
        fflush(stdout)
        if reopened > 0 { exit(6) }
    }
}
