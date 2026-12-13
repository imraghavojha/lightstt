import Foundation

/// Follow each level sample with the original peak and release response.
/// The rendered value may lag by less than 1/16 of a physical pixel at the
/// end of the tallest bar, or one 8-bit opacity step for the Island's dot.
/// Always compare to what is on screen so small changes can accumulate.
public struct MeterMotion {
    private var filtered: CGFloat = 0
    public private(set) var drawn: CGFloat = 0
    private var initialized = false

    public init() {}

    public mutating func update(_ value: Float, scale: CGFloat, island: Bool) -> Bool {
        let target = CGFloat(min(1, max(0, value)))
        if target != filtered {
            filtered = target > filtered ? target : filtered * 0.6 + target * 0.4
        }
        // A 14 point bar moves seven points at either end.
        var tolerance = 1 / (16 * 7 * max(scale, 1))
        if island { tolerance = min(tolerance, 1 / (255 * 0.45 * 3)) }
        // Settle at the exact endpoints without altering the next input's
        // filter state. A silent signal must always come to rest.
        let endpoint = target == 1 || (target == 0 && filtered < tolerance)
        if initialized && abs(filtered - drawn) < tolerance && (!endpoint || drawn == target) {
            return false
        }
        initialized = true
        drawn = endpoint ? target : filtered
        return true
    }
}
