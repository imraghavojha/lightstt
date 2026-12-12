import Foundation

/// Owns only the receipt for an already posted paste. After a transient
/// Accessibility delay one more *read* is allowed. A stalled target cannot
/// strand the receipt or overwrite the terminal result when it replies late.
public final class PasteObservation: @unchecked Sendable {
    public enum Result: Sendable { case observed, pending, rejected }
    private let lock = NSLock()
    private let timeout: DispatchSourceTimer
    private let deadline: DispatchTime
    private let record: @Sendable (Bool) -> Void
    private var confirmed: Bool?
    private var waiter: CheckedContinuation<Bool, Never>?
    private let queue = DispatchQueue.global(qos: .userInitiated)

    public init(
        duration: DispatchTimeInterval = .milliseconds(550),
        record: @escaping @Sendable (Bool) -> Void
    ) {
        self.record = record
        deadline = .now() + duration
        timeout = DispatchSource.makeTimerSource(queue: queue)
        timeout.schedule(deadline: deadline)
        timeout.setEventHandler { [weak self] in self?.finish(false) }
        timeout.activate()
    }

    public var current: Bool {
        lock.withLock { confirmed == nil && DispatchTime.now() < deadline }
    }

    private func finish(_ observed: Bool) {
        let result = observed && DispatchTime.now() < deadline
        var continuation: CheckedContinuation<Bool, Never>?
        let first = lock.withLock {
            guard confirmed == nil else { return false }
            confirmed = result
            continuation = waiter
            waiter = nil
            return true
        }
        guard first else { return }
        timeout.cancel()
        record(result)
        continuation?.resume(returning: result)
    }

    /// Only Shift-to-send waits. The normal paste path remains nonblocking.
    /// The existing deadline settles this wait even if AX never replies.
    public func confirmation() async -> Bool {
        await withCheckedContinuation { result in
            let settled: Bool? = lock.withLock {
                if let confirmed { return confirmed }
                guard waiter == nil else { return false }
                waiter = result
                return nil
            }
            if let settled { result.resume(returning: settled) }
        }
    }

    public func observe(
        _ attempt: @escaping @Sendable (PasteObservation) -> Result
    ) {
        queue.asyncAfter(deadline: .now() + .milliseconds(45)) { [self] in
            guard current else { return finish(false) }
            switch attempt(self) {
            case .observed: finish(true)
            case .rejected: finish(false)
            case .pending:
                queue.asyncAfter(deadline: .now() + .milliseconds(135)) { [self] in
                    guard current else { return finish(false) }
                    finish(attempt(self) == .observed)
                }
            }
        }
    }
}
