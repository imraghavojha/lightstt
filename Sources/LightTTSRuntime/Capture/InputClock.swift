/// Observe the device’s sample position independently of callback delivery.
/// Invalid timestamps break the comparison. A gap is evidence about the
/// device clock, not proof that an app buffer was dropped. Never alter PCM.
public struct InputClock {
    private var expected: Double?
    public private(set) var advanced = false
    public private(set) var reversed = false

    public init() {}

    public mutating func observe(_ position: Double?, frames: UInt32) {
        guard let position, position.isFinite, frames > 0 else {
            expected = nil
            return
        }
        if let expected {
            let jump = position - expected
            if jump >= 1 { advanced = true }
            if jump <= -1 { reversed = true }
        }
        expected = position + Double(frames)
    }
}
