import Foundation

@main enum HandOff {
    static func ready(_ vector: [UInt64]) {
        print(vector)
        fflush(stdout)
    }
    static func clock() -> UInt64 { DispatchTime.now().uptimeNanoseconds }
    static func recording(_ seconds: Int) -> [Float] {
        var data = [Float](repeating: 0, count: seconds * 16000 + 119)
        for frame in data.indices where (frame / 13007) % 5 < 2 {
            data[frame] = Float((frame * 61 + 92) % 533 - 266) * (frame % 27 == 1 ? 0.008 : 0.0006)
        }
        return data
    }
    static func main() throws {
        let args = CommandLine.arguments
        let mode = args[1]
        let length = Int(args[2])!
        let options = Int(args[3])!
        let remove = options & 1 != 0
        let gain = options & 2 != 0
        let count = Int(args[4])!
        let fd = Int32(args[5])!
        if mode == "read" {
            // Use the release helper's read, verify length before replying,
            // and keep the entire returned buffer alive for the outside sample.
            ready([0])
            var result: [Float] = []
            for _ in 0..<count {
                result = []
                let n = Int(readLine()!)!
                let started = clock()
                result = try PCMExchange.read(frames: n, from: fd)
                ready([UInt64(result.count), clock() - started])
            }
            precondition(readLine() == "proof")
            let original = OriginalProcessing.apply(
                recording(length), removeSilence: remove, normalize: gain)
            precondition(
                result.withUnsafeBytes { a in
                    original.withUnsafeBytes { b in
                        a.count == b.count && memcmp(a.baseAddress!, b.baseAddress!, b.count) == 0
                    }
                })
            ready([1])
            return
        }
        let data = PCM16k(samples: recording(length))
        ready([UInt64(data.count)])
        for _ in 0..<count {
            precondition(readLine() == "write")
            let began = clock()
            let audio: PCM16k
            if mode == "stream" {
                audio = AudioProcessing.prepare(data, removeSilence: remove, normalize: gain)
                try PCMExchange.write(frames: audio.count, to: fd, check: {}) { accept in
                    try audio.readChunks(accept)
                }
            } else {
                precondition(mode == "copy")
                audio = data.withSamples {
                    guard
                        let edited = AudioProcessing.transform(
                            $0, removeSilence: remove, normalize: gain)
                    else { return data }
                    return PCM16k(samples: edited)
                }
                try audio.withSamples { try PriorExchange.write($0, to: fd) {} }
            }
            let elapsed = clock() - began
            ready([UInt64(audio.count), elapsed])
            precondition(readLine() == "ack")
            withExtendedLifetime((audio, data)) {}
        }
        precondition(readLine() == "proof")
        let original = recording(length)
        precondition(
            data.withSamples { input in
                input.elementsEqual(original) { $0.bitPattern == $1.bitPattern }
            })
        ready([1])
    }
}
