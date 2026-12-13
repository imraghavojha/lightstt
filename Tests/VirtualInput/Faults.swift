import Foundation

@main enum SignatureTest {
    static func main() {
        let data = [500, 1250, 750, 875, 0].map { hz in
            (0..<16000).map { sample in
                Float(0.25 * sin(Double(sample * hz) * (2 * Double.pi / 16000)))
            }
        }
        var count = 0
        func check(_ samples: [Float], _ index: Int, _ frames: Int, _ expected: Bool) {
            let row = samples.withUnsafeBufferPointer {
                Signature.measure($0, expected: index, frames: frames)
            }
            precondition(row.last == (expected ? 1 : 0))
            count += 1
        }
        for i in data.indices {
            let frames = Signature.rates[i]
            for j in data.indices { check(data[j], i, frames, i == j) }
            check(Array(data[i].dropLast(3)), i, frames, false)
            check(data[i] + [0, 0, 0], i, frames, false)
            var corrupt = data[i]
            corrupt.replaceSubrange(3900..<6900, with: data[(i + 1) % 5][3900..<6900])
            check(corrupt, i, frames, false)
        }
        print("PASS", count, "signature controls, swaps, dropouts and length faults")
    }
}
