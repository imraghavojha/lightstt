import Foundation

/// One posted paste, bounded Accessibility reads and one terminal receipt.
/// A slow editor may need time to consume the clipboard. That extra time never
/// authorizes sending Return to an editor the user might now be typing in.
public final class PasteObservation: @unchecked Sendable {
    public enum Result: Sendable { case observed, pending, unchanged, rejected }
    private enum Purpose { case evidence, restoration, nextWrite, send }
    private typealias Waiter = CheckedContinuation<Bool, Never>
    private let lock = NSLock()
    private let timeout: DispatchSourceTimer
    private let deadline: DispatchTime
    private let deferredCheck: DispatchTime
    private let sendDeadline: DispatchTime
    private let reservedSendCheck: DispatchTime
    private let finalSendCheck: DispatchTime
    private let record: @Sendable (Bool) -> Void
    private var confirmed: Bool?
    private var waiters: [Purpose: Waiter] = [:]
    private let queue = DispatchQueue.global(qos: .userInitiated)

    public init(
        duration: DispatchTimeInterval = .milliseconds(550),
        record: @escaping @Sendable (Bool) -> Void
    ) {
        self.record = record
        let posted = DispatchTime.now()
        deadline = posted + duration
        deferredCheck = posted + .milliseconds(1500)
        reservedSendCheck = posted + .milliseconds(445)
        finalSendCheck = posted + .milliseconds(490)
        sendDeadline = min(deadline, posted + .milliseconds(550))
        timeout = DispatchSource.makeTimerSource(queue: queue)
        timeout.schedule(deadline: deadline)
        timeout.setEventHandler { [weak self] in self?.finish(false) }
        timeout.activate()
    }

    public var current: Bool {
        lock.withLock { confirmed == nil && DispatchTime.now() < deadline }
    }

    private func finish(_ observed: Bool) {
        var pending: [Purpose: Waiter] = [:]
        let result: Bool? = lock.withLock {
            guard confirmed == nil else { return nil }
            let matched = observed && DispatchTime.now() < deadline
            confirmed = matched
            swap(&pending, &waiters)
            return matched
        }
        guard let result else { return }
        timeout.cancel()
        record(result)
        for waiter in pending.values { waiter.resume(returning: result) }
    }

    private func wait(_ purpose: Purpose) async -> Bool {
        await withCheckedContinuation { result in
            let settled: Bool? = lock.withLock {
                if let confirmed { return confirmed }
                guard waiters[purpose] == nil else { return false }
                waiters[purpose] = result
                return nil
            }
            if let settled {
                result.resume(returning: settled)
            } else if purpose == .send && sendDeadline < deadline {
                queue.asyncAfter(deadline: sendDeadline) { [self] in
                    let send = lock.withLock { waiters.removeValue(forKey: .send) }
                    send?.resume(returning: false)
                }
            }
        }
    }

    public func confirmation() async -> Bool { await wait(.evidence) }

    func waitBeforeNextWrite() async { _ = await wait(.nextWrite) }

    func waitBeforeRestore() async { _ = await wait(.restoration) }

    func confirmedReturnDeadline() async -> DispatchTime? {
        guard DispatchTime.now() < sendDeadline, await wait(.send),
            DispatchTime.now() < sendDeadline
        else { return nil }
        return sendDeadline
    }

    /// A quick metadata change can bring the second check forward, but can
    /// never authorize Return. Only a full exact read can do that.
    public func observe(
        changed: (@Sendable () -> Bool)? = nil,
        _ attempt: @escaping @Sendable (PasteObservation) -> Result
    ) {
        queue.asyncAfter(deadline: .now() + .milliseconds(45)) { [self] in
            guard current else { return finish(false) }
            switch attempt(self) {
            case .observed: finish(true)
            case .rejected: finish(false)
            case .pending, .unchanged:
                queue.asyncAfter(deadline: .now() + .milliseconds(135)) { [self] in
                    guard current else { return finish(false) }
                    // Two reads before 200 ms miss deferred editors. Reserve
                    // the second for the Return window if the cursor has not
                    // moved and send-on-Shift is actually awaiting proof.
                    if .now() < reservedSendCheck, reservedSendCheck < sendDeadline,
                        lock.withLock({ waiters[.send] != nil }), changed?() != true
                    {
                        queue.asyncAfter(deadline: reservedSendCheck) { [self] in
                            retry(attempt, reserveLast: changed != nil)
                        }
                    } else {
                        retry(attempt, reserveLast: changed != nil)
                    }
                }
            }
        }
    }

    private func retry(
        _ attempt: @escaping @Sendable (PasteObservation) -> Result,
        reserveLast: Bool = false
    ) {
        guard current else { return finish(false) }
        let result = attempt(self)
        // A responsive editor can queue a paste without changing selection
        // or length. Protect that clipboard until one late read. A mismatch
        // or a secure field is always final.
        guard result == .unchanged, deferredCheck < deadline, .now() < deferredCheck else {
            return finish(result == .observed)
        }
        // A cursor hint can be transient. Preserve one last opportunity
        // for a changed editor inside the original deadline. Never post a
        // second paste or take a metadata change as proof of insertion.
        // A second hint can spend the last 60 ms on metadata alone. Go
        // straight to the exact read. When the first hint arrived early,
        // use the original reserved slot and leave time to post Return.
        let next = DispatchTime.now() < reservedSendCheck ? reservedSendCheck : finalSendCheck
        if reserveLast, .now() < next, next < sendDeadline,
            lock.withLock({ waiters[.send] != nil })
        {
            queue.asyncAfter(deadline: next) { [self] in
                guard current else { return finish(false) }
                if .now() < sendDeadline, lock.withLock({ waiters[.send] != nil }) {
                    retry(attempt)
                } else {
                    deferConfirmation(attempt)
                }
            }
            return
        }
        deferConfirmation(attempt)
    }

    private func deferConfirmation(_ attempt: @escaping @Sendable (PasteObservation) -> Result) {
        queue.asyncAfter(deadline: deferredCheck) { [self] in
            guard current else { return finish(false) }
            finish(attempt(self) == .observed)
        }
    }
}
