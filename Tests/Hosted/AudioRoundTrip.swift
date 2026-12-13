import Foundation

enum SpeechError: Error { case audio(String) }

@main struct Check {
    static func main() throws {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        var baselineFailures = 0
        for size in [160, 1024, 16_383, 16_384, 16_385, 46_749, 240_000, 960_000, 4_800_000] {
            var original = (0..<size).map { Float(($0 % 511) - 255) / 512 }
            original[0] = -0.5
            original[size - 1] = 0.75
            try RecordingWAV.encode(original).write(to: url)
            let iterations = size < 300_000 ? 60 : 15
            func test(_ read: (URL) throws -> [Float]) throws -> [Double] {
                var times = [Double]()
                var mismatches = 0
                var length = -1
                for _ in 0..<iterations {
                    let start = DispatchTime.now().uptimeNanoseconds
                    let value = try read(url)
                    times.append(Double(DispatchTime.now().uptimeNanoseconds - start) / 1e6)
                    length = value.count
                    let different = zip(original, value).reduce(0) {
                        $0 + ($1.0.bitPattern == $1.1.bitPattern ? 0 : 1)
                    }
                    mismatches += different + abs(value.count - original.count)
                }
                times.sort()
                return [
                    Double(length), Double(mismatches), times[iterations / 2],
                    times[Int(ceil(0.95 * Double(iterations))) - 1],
                ]
            }
            print("LAB roundtrip.check [\(size),\(iterations)]")
            fflush(stdout)
            let current = try test(AudioFileReader.read)
            precondition(current[0] == Double(size) && current[1] == 0)
            print("LAB roundtrip.candidate.\(size) \(current)")
            fflush(stdout)
            do {
                let baseline = try test(BaselineReader.read)
                print("LAB roundtrip.baseline.\(size) \(baseline)")
            } catch {
                baselineFailures += 1
                print("LAB roundtrip.baseline_error \(size)")
            }
            fflush(stdout)
        }
        precondition(baselineFailures == 0, "baseline read threw an error")
    }
}
