import Foundation

@main enum Cost {
    static func clock() -> Int {
        var now = timespec()
        precondition(clock_gettime(CLOCK_THREAD_CPUTIME_ID, &now) == 0)
        return Int(now.tv_sec) * 1_000_000_000 + Int(now.tv_nsec)
    }
    @inline(never) static func check(_ input: UnsafeBufferPointer<Float>) -> Int {
        input.count + Int(input[input.count / 2].bitPattern)
    }
    @inline(never) static func measure(_ input: PCM16k, _ prior: Bool, _ phase: Int) -> Int {
        if phase == 0 {
            let bins = input.withSamples {
                prior ? PriorProcessing.waveform($0) : AudioProcessing.waveform($0)
            }
            return bins.reduce(0) { $0 &+ Int($1.bitPattern) }
        }
        if phase == 1 {
            return input.withSamples { p in
                if prior { return PriorProcessing.speechSegments(p).count }
                return AudioProcessing.speechSegments(p).count
            }
        }
        let audio =
            prior
            ? PriorProcessing.prepare(input, removeSilence: phase == 3, normalize: true)
            : AudioProcessing.prepare(input, removeSilence: phase == 3, normalize: true)
        var value = audio.count
        audio.readChunks { value &+= check($0) }
        return value
    }
    static func main() {
        for (seconds, repeats) in [(3, 256), (60, 12), (900, 1)] {
            var data = [Float](repeating: 0, count: seconds * 16000 + 119)
            for i in data.indices where (i / 13007) % 5 < 2 {
                data[i] = Float((i * 61 + 92) % 533 - 266) * (i % 27 == 1 ? 0.008 : 0.0006)
            }
            let pcm = PCM16k(samples: data)
            for phase in 0..<4 {
                let expected = measure(pcm, true, phase)
                precondition(expected == measure(pcm, false, phase))
                var times: [Int] = []
                for old in [true, false, false, true, false, true, true, false] {
                    var acc = 0
                    let began = clock()
                    for _ in 0..<repeats { acc &+= measure(pcm, old, phase) }
                    let elapsed = clock() - began
                    precondition(acc == expected &* repeats)
                    times.append(elapsed / repeats)
                }
                print("LAB ordered.power", [seconds, phase] + times)
            }
        }
    }
}
