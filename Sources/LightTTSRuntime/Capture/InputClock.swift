/// A sample position jump alone cannot distinguish a clock reset from an
/// interval with no frames. Check the adjacent host timestamps too. Neither
/// observation proves lost speech or authorizes changing the delivered PCM.
public struct InputClock {
    public enum Interval: Int, Sendable {
        case none, atLeast10ms, atLeast100ms, atLeast1s

        public var minimumMilliseconds: UInt16? {
            switch self {
            case .none: return nil
            case .atLeast10ms: return 10
            case .atLeast100ms: return 100
            case .atLeast1s: return 1000
            }
        }
    }
    private let rate: Double
    private let framesPerTick: Double
    private var expected: Double?
    private var previousHost: UInt64?
    private var previousFrames: UInt32 = 0
    public private(set) var advanced = false
    public private(set) var reversed = false
    public private(set) var longest = Interval.none

    public init(sampleRate: Double = 0, hostFrequency: Double = 0) {
        rate = sampleRate
        framesPerTick = hostFrequency > 0 ? sampleRate / hostFrequency : 0
    }

    public mutating func observe(_ position: Double?, frames: UInt32, host: UInt64? = nil) {
        guard let position, position.isFinite, frames > 0 else {
            expected = nil
            return
        }
        if let expected {
            let jump = position - expected
            if jump >= 1 {
                advanced = true
                if let previousHost, let host, host > previousHost, rate > 0 {
                    let elapsed = Double(host - previousHost) * framesPerTick
                    let observed = jump + Double(previousFrames)
                    // Within one frame, allowing 0.1% oscillator drift.
                    if abs(observed - elapsed) <= max(1, observed * 0.001) {
                        if jump >= rate {
                            longest = .atLeast1s
                        } else if jump >= rate * 0.1 && longest != .atLeast1s {
                            longest = .atLeast100ms
                        } else if jump >= rate * 0.01 && longest == .none {
                            longest = .atLeast10ms
                        }
                    }
                }
            }
            if jump <= -1 { reversed = true }
        }
        expected = position + Double(frames)
        previousHost = host
        previousFrames = frames
    }
}
