import AVFoundation
import Darwin

protocol Source: AnyObject {
    init?(_ format: AVAudioFormat)
    func receive<Sink: MicrophoneSink>(_ buffer: AVAudioPCMBuffer, into samples: inout Sink)
        -> Float?
    func finish<Sink: MicrophoneSink>(into samples: inout Sink)
    var failed: Bool { get }
}
extension EagerStream: Source {}
extension FirstStream: Source {}
extension MicrophoneStream: Source {}

@main enum Repeats {
    struct Counts: MicrophoneSink, Equatable {
        var frames = 0
        var check: UInt64 = 0
        mutating func store(_ values: UnsafeBufferPointer<Float>) {
            frames += values.count
            check &+= UInt64(values[0].bitPattern) &+ UInt64(values[values.count - 1].bitPattern)
        }
    }
    @inline(never)
    static func run<T: Source>(
        _ source: T.Type, _ buffer: AVAudioPCMBuffer, _ duration: Int, _ length: Int
    ) -> (Counts, Int) {
        let rate = Int(buffer.format.sampleRate)
        let c = T(buffer.format)!
        var remaining = duration * rate
        var state = Counts()
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        while remaining > 0 {
            let n = min(length, remaining)
            buffer.frameLength = UInt32(n)
            if let level = c.receive(buffer, into: &state) {
                state.check &+= UInt64(level.bitPattern)
            }
            remaining -= n
        }
        c.finish(into: &state)
        let cpu = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start
        precondition(!c.failed && state.frames == duration * 16000)
        return (state, Int(cpu))
    }
    static func main() {
        let orders = [[0, 1, 2], [2, 1, 0], [1, 2, 0], [0, 2, 1], [2, 0, 1], [1, 0, 2]]
        for (rate, channels) in [
            (8000, 1), (16000, 1), (24000, 1), (44100, 1), (44100, 2), (48000, 1), (48000, 2),
        ] {
            let format = AVAudioFormat(
                standardFormatWithSampleRate: Double(rate), channels: UInt32(channels))!
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!
            for channel in 0..<channels {
                for n in 0..<4096 {
                    buffer.floatChannelData![channel][n] = Float(
                        0.03 * sin(Double((n + 1) * (channel + 1)) * 0.031))
                }
            }
            for frames in [64, 128, 512, 1024] {
                let ref = run(EagerStream.self, buffer, 60, frames)
                for (round, order) in orders.enumerated() {
                    for index in order {
                        let result: (Counts, Int)
                        switch index {
                        case 0: result = run(EagerStream.self, buffer, 60, frames)
                        case 1: result = run(FirstStream.self, buffer, 60, frames)
                        default: result = run(MicrophoneStream.self, buffer, 60, frames)
                        }
                        precondition(result.0 == ref.0)
                        print("LAB stream.cost", [rate, channels, frames, round, index, result.1])
                    }
                }
                fflush(stdout)
            }
        }
    }
}
