import Foundation

/// Route readback and the arrival of converted frames are independent observations.
public struct InputHealth: Sendable {
    public enum Signal: String, Sendable {
        case waiting, silent, receiving
    }
    public private(set) var signal = Signal.waiting
    private var lastArrival: TimeInterval
    private var lastSound: TimeInterval?

    public init(now: TimeInterval) { lastArrival = now }

    public static func verified(expected: UInt32, actual: UInt32?) -> Bool {
        expected != 0 && actual == expected
    }

    public mutating func receive(level: Float, now: TimeInterval) {
        guard level.isFinite else { return }
        lastArrival = now
        if level > 0 { lastSound = now }
        signal = lastSound.map { now - $0 < 0.5 } == true ? .receiving : .silent
    }

    // Headsets may need extra time to switch into their input profile.
    // Once frames arrive, retain the shorter mid-recording deadline.
    func timeUntilStall(now: TimeInterval) -> TimeInterval {
        lastArrival + (signal == .waiting ? 4 : 2) - now
    }
    public func stalled(now: TimeInterval) -> Bool { timeUntilStall(now: now) <= 0 }
}
