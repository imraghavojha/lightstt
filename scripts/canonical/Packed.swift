import AVFoundation
import Darwin

@main enum Bench {
    // The extractor compiles the precise production types from each revision.
    static func run<P: AnyObject>(
        _ hz: Int, _ width: Int, _ step: Int, _ rounds: Int,
        create: (AVAudioFormat, UInt32) -> P,
        fill: (P, UInt32, (UnsafeMutablePointer<AudioBufferList>) -> OSStatus) -> Bool,
        consume: (P, (AVAudioPCMBuffer) -> Void) -> Void,
        full: (P) -> Bool
    ) -> (Int, Int) {
        let fmt = AVAudioFormat(standardFormatWithSampleRate: Double(hz), channels: UInt32(width))!
        let threshold = hz * 6 / 100
        let packet = create(fmt, UInt32(threshold + 4096))
        let data = (0..<4096).map { Float($0 * 3 + 7) }
        let table = (0..<1000).map { i in [1, 4096, 9, 100, 128, 1107, 20, 7, 512, 63, 61][i % 11] }
        var samples = 0
        var total = 0
        var calls = 0
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        var sum = 0
        data.withUnsafeBufferPointer { buf in
            while total < rounds {
                let frames = step > 0 ? step : table[calls % 1000]
                precondition(
                    fill(packet, UInt32(frames)) { list in
                        for plane in UnsafeMutableAudioBufferListPointer(list) {
                            memcpy(plane.mData!, buf.baseAddress!, frames * 4)
                        }
                        return noErr
                    })
                samples += frames
                calls += 1
                total += frames
                if samples >= threshold || full(packet) || total >= rounds {
                    consume(packet) { view in
                        let n = Int(view.frameLength)
                        let x = view.floatChannelData![width - 1]
                        precondition(n > 0 && x[0] == 7 && x[n - 1] == Float((n - 1) * 3 + 7))
                        sum += Int(x[n / 2])
                    }
                    samples = 0
                }
            }
        }
        return (Int(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start), sum)
    }

    static func main() {
        for hz in [16000, 44100, 48000, 96000] {
            for width in [1, 2] {
                let fmt = AVAudioFormat(
                    standardFormatWithSampleRate: Double(hz), channels: UInt32(width))!
                let scratch = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: 4096)!
                for step in [0, 64, 128, 512, 1024, 2048] {
                    var times = [hz, width, step]
                    var proof: Int?
                    for control in [true, false, false, true, false, true, true, false] {
                        let item: (Int, Int)
                        if control {
                            item = run(
                                hz, width, step, hz * 60,
                                create: { PriorBlock(format: $0, capacity: $1)! },
                                fill: { $0.append($1, render: $2) },
                                consume: { $0.consume(into: scratch, $1) }, full: { $0.full })
                        } else {
                            item = run(
                                hz, width, step, hz * 60,
                                create: { InputBlock(format: $0, capacity: $1)! },
                                fill: { $0.append($1, render: $2) }, consume: { $0.consume($1) },
                                full: { $0.full })
                        }
                        precondition(proof == nil || proof == item.1)
                        proof = item.1
                        times.append(item.0)
                    }
                    print("LAB packets.packed", times)
                }
            }
        }
    }
}
