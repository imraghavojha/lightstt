import Foundation

/// Independent of Core Audio. Verify the unmodified 16 kHz result after
/// conversion and Stop, including all callback boundaries and the flushed tail.
enum Signature {
    static let rates = [16_000, 48_000, 8_000, 44_100, 32_000]
    static let channels = [1, 2, 1, 2, 1]
    private static let tones = [500, 1_250, 750, 875, 0]

    static func measure(
        _ samples: UnsafeBufferPointer<Float>, expected: Int, frames: Int
    ) -> [Int] {
        let n = samples.count
        let target = 16_000 * frames / rates[expected]
        let count = 3200
        let tone = tones[expected]
        let step = 2 * Double.pi * Double(tone) / 16_000
        let coefficient = 2 * cos(step)
        var windows = 0
        var valid = 0
        var worst = 1.0
        var amplitude = 0.0
        // Skip the filter transient at each edge for frequency only.
        // Frame accounting always includes the entire buffer.
        for start in stride(from: 512, through: n - count - 512, by: count) {
            var a = 0.0
            var b = 0.0
            var energy = 0.0
            for i in start..<(start + count) {
                let x = Double(samples[i])
                energy += x * x
                let next = x + coefficient * a - b
                b = a
                a = next
            }
            let rms = sqrt(energy / Double(count))
            let purity =
                energy > 0
                ? 2 * (a * a + b * b - coefficient * a * b) / (Double(count) * energy) : 0
            worst = min(worst, purity)
            amplitude = max(amplitude, rms)
            if tone == 0 ? energy == 0 : purity > 0.96 && (0.14...0.21).contains(rms) { valid += 1 }
            windows += 1
        }
        let passed =
            windows >= 3 && windows == valid && abs(target - n) <= 1
            && (tone != 0 || samples.allSatisfy { $0 == 0 })
        return [
            expected, frames, target, n, windows, valid, Int(worst * 1000), Int(amplitude * 1000),
            passed ? 1 : 0,
        ]
    }
}
