/// A release event is authoritative. When the OS loses one, require a
/// positively observed hold and two separated up readings from a trusted
/// source before synthesizing a release. The capture stream supplies ticks.
public struct ShortcutContact {
    private var earliest: Double?
    private var witnessed = false
    private var firstUp: Double?
    private var next = 0.0

    public init() {}

    public mutating func begin(at now: Double, minimumHold: Double = 0, heldAtPress: Bool = false) {
        earliest = now + minimumHold
        witnessed = minimumHold <= 0 && heldAtPress
        firstUp = nil
        next = now
    }

    public mutating func clear() {
        earliest = nil
        witnessed = false
        firstUp = nil
    }

    public mutating func released(at now: Double, read: () -> Bool?) -> Bool {
        guard let earliest, now >= next, now >= earliest else { return false }
        next = now + 0.25
        guard let held = read() else {
            witnessed = false
            firstUp = nil
            return false
        }
        if held {
            witnessed = true
            firstUp = nil
            return false
        }
        guard witnessed else { return false }
        guard let firstUp else {
            self.firstUp = now
            return false
        }
        guard now - firstUp >= 0.2 else { return false }
        clear()
        return true
    }
}
