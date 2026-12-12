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
    private var finished = false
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
        lock.withLock { !finished && DispatchTime.now() < deadline }
    }

    private func finish(_ observed: Bool) {
        let first = lock.withLock {
            guard !finished else { return false }
            finished = true
            return true
        }
        guard first else { return }
        timeout.cancel()
        record(observed && DispatchTime.now() < deadline)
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
