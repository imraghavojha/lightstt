import Foundation

/// Both clocks must share the same monotonic timebase. The converter must
/// be able to timestamp an arrival even if the UI thread cannot run.
@MainActor public protocol InputScheduling: RuntimeScheduling {
    var sampleTime: @Sendable () -> TimeInterval { get }
}

/// One per attempt. Only the serial converter and main actor touch this
/// state. PCM, the hardware render thread and UI code never enter this lock.
final class InputActivity: @unchecked Sendable {
    private let now: @Sendable () -> TimeInterval
    private let lock = NSLock()
    private var health: InputHealth
    private var pending: Float?
    private var silentUpdates = 0
    private var requireProgress: Bool

    init(now: @escaping @Sendable () -> TimeInterval, requireProgress: Bool) {
        self.now = now
        self.health = InputHealth(now: now())
        self.requireProgress = requireProgress
    }

    var snapshot: InputHealth { lock.withLock { health } }

    func opened() {
        let timestamp = now()
        lock.withLock {
            if health.signal == .waiting { health = InputHealth(now: timestamp) }
        }
    }

    func setProgressRequired(_ needed: Bool) {
        lock.withLock { requireProgress = needed }
    }

    /// Return true only for the task that should drain the meter. Preserve
    /// peaks if the UI falls behind. A silent device keeps its arrival time
    /// current without scheduling hundreds of identical UI updates.
    func offer(_ value: Float) -> Bool {
        guard value.isFinite else { return false }
        let timestamp = now()
        return lock.withLock {
            let previous = health.signal
            health.receive(level: value, now: timestamp)
            if value != 0 { silentUpdates = 0 }
            if let peak = pending {
                pending = health.signal == .silent ? 0 : max(value, peak)
                return false
            }
            // After 32 zero updates even the tallest bar has settled.
            // Held shortcuts still need every release check.
            guard requireProgress || previous != health.signal || silentUpdates < 32 else {
                return false
            }
            pending = value
            return true
        }
    }

    func drain() -> Float? {
        lock.withLock {
            defer { pending = nil }
            if pending == 0 && silentUpdates < 32 { silentUpdates += 1 }
            return pending
        }
    }
}
