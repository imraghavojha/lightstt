import AVFoundation
import Darwin

/// Fixed packet contents remain untouched so all versions see identical bytes.
@main enum DrainCost {
    struct Sink: MicrophoneSink {
        var count = 0
        var hash: UInt32 = 0
        mutating func store(_ frames: UnsafeBufferPointer<Float>) {
            count += frames.count
            hash = (hash &* 65599) ^ frames[frames.count / 2].bitPattern
        }
    }
    static func main() {
        let cases = [
            (48000, 2, 512), (44100, 2, 128), (16000, 1, 512), (8000, 1, 80), (16000, 1, 4800),
            (48000, 2, 4800), (16000, 1, 7680), (8000, 1, 7680),
        ]
        for (hz, channels, n) in cases {
            let f = AVAudioFormat(
                standardFormatWithSampleRate: Double(hz), channels: UInt32(channels))!
            let buffer = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: UInt32(n))!
            buffer.frameLength = UInt32(n)
            for c in 0..<channels {
                for i in 0..<n {
                    buffer.floatChannelData![c][i] = Float((i * 131 + c) % 103 - 51) / 1024
                }
            }
            let count = hz * 60 / n
            for repeatID in 0..<8 {
                autoreleasepool {
                    let stream = MicrophoneStream(f)!
                    var total = Sink()
                    var accumulated = Float.zero
                    let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
                    for _ in 0..<count { accumulated += stream.receive(buffer, into: &total) ?? 0 }
                    stream.finish(into: &total)
                    let elapsed = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start
                    precondition(!stream.failed && accumulated > 0)
                    let target = Int((Double(count * n) * 16000.0 / Double(hz)).rounded())
                    precondition(abs(total.count - target) <= 1)
                    print(
                        "LAB drain.cost",
                        [
                            hz, channels, n, repeatID, count, total.count, Int(total.hash),
                            Int(elapsed),
                        ])
                }
            }
        }
    }
}
