import Foundation

/// Independent pre-change definitions are extracted from the pinned Git tree.
/// This executable has no model or AVFoundation dependency.
@main
struct ArchiveComparison {
    static func audio(length: Int, seed: Int) -> [Float] {
        var state = UInt64(seed)
        return (0..<length).map { i in
            if i.isMultiple(of: 320) {
                state = state &* 6_364_136_223_846_793_005 &+ 1
            }
            let active = state >> 58 < (1 << (seed % 7))
            return active ? Float((i + seed) % 511 - 255) / 512 : 0
        }
    }

    static func check(_ input: [Float]) {
        for bins in [1, 3, 4, 7, 48, 61] {
            let before = OriginalProcessing.waveform(input, bins: bins)
            let after = AudioProcessing.waveform(input, bins: bins)
            precondition(before.elementsEqual(after) { $0.bitPattern == $1.bitPattern })
        }
        let a = OriginalProcessing.speechSegments(input)
        let b = AudioProcessing.speechSegments(input)
        precondition(
            a.count == b.count
                && zip(a, b).allSatisfy {
                    $0.start == $1.start && $0.end == $1.end
                })
        for silence in [true, false] {
            for normalize in [true, false] {
                let expected = OriginalProcessing.apply(
                    input, removeSilence: silence, normalize: normalize)
                let actual = AudioProcessing.apply(
                    input, removeSilence: silence, normalize: normalize)
                precondition(expected.elementsEqual(actual) { $0.bitPattern == $1.bitPattern })
                let prepared = AudioProcessing.prepare(
                    PCM16k(samples: input), removeSilence: silence, normalize: normalize)
                precondition(prepared.count == expected.count)
                var offset = 0
                prepared.readChunks { chunk in
                    let end = offset + chunk.count
                    precondition(
                        expected[offset..<end].elementsEqual(chunk) {
                            $0.bitPattern == $1.bitPattern
                        })
                    if normalize { precondition(chunk.count <= 64000) }
                    offset = end
                }
                precondition(offset == expected.count)
                precondition(
                    prepared.samples.elementsEqual(expected) { $0.bitPattern == $1.bitPattern })
            }
        }
        precondition(OriginalWAV.encode(input) == RecordingWAV.encode(input))
    }

    static func verifyFiles(at root: URL) throws {
        let output = root.appendingPathComponent("Recordings/test.wav")
        let settings = root.appendingPathComponent("history.json")
        var fail = true
        let persistence = HistoryPersistence()
        let input = audio(length: 240_037, seed: 3)
        let json = Data("[]".utf8)
        let original = Data("previous".utf8)
        try FileManager.default.createDirectory(
            at: output.deletingLastPathComponent(), withIntermediateDirectories: true)
        try original.write(to: output)
        persistence.enqueueRecording(named: "test.wav", bytes: input.count * 4) { file in
            if fail {
                try file.write(contentsOf: Data([1, 2, 3]))
                throw CocoaError(.fileWriteOutOfSpace)
            }
            try RecordingWAV.write(input, to: file)
        }
        precondition(persistence.save(json, in: root, fallback: nil).error != nil)
        precondition(persistence.pendingCount == 1 && persistence.pendingBytes == input.count * 4)
        let previous = try Data(contentsOf: output)
        let files = try FileManager.default.contentsOfDirectory(
            atPath: output.deletingLastPathComponent().path)
        precondition(previous == original && files == ["test.wav"])
        precondition(!FileManager.default.fileExists(atPath: settings.path))
        fail = false
        precondition(persistence.save(json, in: root, fallback: nil).error == nil)
        precondition(persistence.pendingCount == 0 && persistence.pendingBytes == 0)
        let saved = try Data(contentsOf: output)
        let index = try Data(contentsOf: settings)
        precondition(saved == OriginalWAV.encode(input) && index == json)
        persistence.enqueueRecording(named: "removed.wav") { _ in
            preconditionFailure("deleted item resurrected")
        }
        persistence.discardRecording(named: "removed.wav")
        precondition(persistence.save(json, in: root, fallback: nil).error == nil)
    }

    static func run(_ variant: String, seconds: Int, repeats: Int, at root: URL) throws {
        let input = audio(length: 16000 * seconds + 71, seed: 4)
        let persistence = HistoryPersistence()
        let content = Data("[]".utf8)
        print("READY")
        fflush(stdout)
        precondition(readLine() == "begin")
        var counts = [Int]()
        var times = [Double]()
        for _ in 0..<repeats {
            let begin = DispatchTime.now().uptimeNanoseconds
            let segments: Int
            let filtered: [Float]
            if variant == "before" {
                segments = OriginalProcessing.speechSegments(input).count
                filtered = OriginalProcessing.apply(input, removeSilence: true, normalize: false)
                persistence.enqueueRecording(OriginalWAV.encode(input), named: "take.wav")
            } else {
                segments = AudioProcessing.speechSegments(input).count
                filtered = AudioProcessing.apply(input, removeSilence: true, normalize: false)
                persistence.enqueueRecording(named: "take.wav") { file in
                    try RecordingWAV.write(input, to: file)
                }
            }
            let result = persistence.save(content, in: root, fallback: nil)
            precondition(result.error == nil)
            counts.append(segments + filtered.count)
            times.append(Double(DispatchTime.now().uptimeNanoseconds - begin) / 1e6)
        }
        print("DONE", counts.reduce(0, +), times)
        fflush(stdout)
        precondition(readLine() == "verify")
        let file = try Data(contentsOf: root.appendingPathComponent("Recordings/take.wav"))
        precondition(file == OriginalWAV.encode(input))
    }

    static func main() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let args = CommandLine.arguments
        if args.count > 1 {
            try run(args[1], seconds: Int(args[2])!, repeats: Int(args[3])!, at: root)
            return
        }
        let silence = PCM16k(positiveZeroFrames: 16_000 * 3600 + 29)
        for normalize in [true, false] {
            let kept = AudioProcessing.prepare(silence, removeSilence: false, normalize: normalize)
            precondition(kept.isZeroFilled)
            var frames = 0
            kept.readChunks { chunk in
                precondition(chunk.count <= 64_000 && chunk.allSatisfy { $0.bitPattern == 0 })
                frames += chunk.count
            }
            precondition(frames == silence.count)
            let cut = AudioProcessing.prepare(silence, removeSilence: true, normalize: normalize)
            precondition(cut.isEmpty)
        }
        check([])
        check([-0.0, 0, -1, 1, .nan, .greatestFiniteMagnitude])
        // A reassociated sum can flip an energy decision or change the
        // normalization gain by one bit. Check both sides of every boundary.
        for size in [
            319, 320, 321, 1279, 1280, 1281, 15_999, 16_000, 16_001, 63_999, 64_000, 64_001,
        ] {
            for amplitude in [Float(0.01), Float(0.03), Float(0.12)] {
                let values = [
                    amplitude, -amplitude, amplitude.nextUp, amplitude.nextDown, -Float.zero,
                ]
                check((0..<size).map { values[($0 / 320) % values.count] })
            }
        }
        print("PASS 36 energy-boundary cases and six waveform sizes per case")
        for gap in [0, 1, 9, 10, 11, 19, 20, 21, 22, 30, 40] {
            var input = [Float](repeating: 0, count: (gap + 2) * 320 + 1)
            input[0] = -1
            input[(gap + 1) * 320] = 0.75
            check(input)
        }
        for seed in 1...1024 {
            check(audio(length: (seed * 7919) % 60011, seed: seed))
        }
        for count in [63_999, 64_000, 64_001, 128_000, 128_001, 999_977] {
            for seed in [1, 2, 3, 6] { check(audio(length: count, seed: seed)) }
        }
        print("PASS 24 multi-chunk normalization, removal and repeated read controls")
        try verifyFiles(at: root)
        print("PASS 1037 segmentation, normalization and WAV cases plus atomic failure and retry")
    }
}
