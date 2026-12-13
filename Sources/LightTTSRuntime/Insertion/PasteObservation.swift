import Foundation

/// One posted paste, bounded Accessibility reads and one terminal receipt.
/// A slow editor may need time to consume the clipboard. That extra time never
/// authorizes sending Return to an editor the user might now be typing in.
public final class PasteObservation: @unchecked Sendable {
    static let readGrace: DispatchTimeInterval = .milliseconds(1500)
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
    // Seal evidence before recording it. Waiters that arrive during the
    // callback join its queue and cannot publish a Return ahead of the result.
    private var sealed = false
    private var confirmed: Bool?
    private var waiters: [Purpose: Waiter] = [:]
    private let queue = DispatchQueue.global(qos: .userInteractive)

    public init(
        duration: DispatchTimeInterval = .milliseconds(550),
        record: @escaping @Sendable (Bool) -> Void
    ) {
        self.record = record
        let posted = DispatchTime.now()
        deadline = posted + duration
        deferredCheck = posted + Self.readGrace
        reservedSendCheck = posted + .milliseconds(356)
        finalSendCheck = posted + .milliseconds(470)
        sendDeadline = min(deadline, posted + .milliseconds(550))
        timeout = DispatchSource.makeTimerSource(queue: queue)
        timeout.schedule(deadline: deadline)
        timeout.setEventHandler { [weak self] in self?.finish(false) }
        timeout.activate()
    }

    public var current: Bool {
        lock.withLock { !sealed && DispatchTime.now() < deadline }
    }

    private func finish(_ observed: Bool) {
        let result: Bool? = lock.withLock {
            guard !sealed else { return nil }
            sealed = true
            return observed && DispatchTime.now() < deadline
        }
        guard let result else { return }
        timeout.cancel()
        record(result)
        var pending: [Purpose: Waiter] = [:]
        lock.withLock {
            confirmed = result
            swap(&pending, &waiters)
        }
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
        scheduleProof(at: .now() + .milliseconds(45)) { [self] in
            guard current else { return finish(false) }
            switch attempt(self) {
            case .observed: finish(true)
            case .rejected: finish(false)
            case .pending, .unchanged:
                scheduleProof(at: .now() + .milliseconds(135)) { [self] in
                    guard current else { return finish(false) }
                    // Two reads before 200 ms miss deferred editors. Reserve
                    // the second for the Return window if the cursor has not
                    // moved and send-on-Shift is actually awaiting proof.
                    if .now() < reservedSendCheck, reservedSendCheck < sendDeadline,
                        lock.withLock({ waiters[.send] != nil }), changed?() != true
                    {
                        scheduleProof(at: reservedSendCheck) { [self] in
                            retry(attempt, reserveLast: changed != nil, finalOnly: true)
                        }
                    } else {
                        retry(attempt, reserveLast: changed != nil)
                    }
                }
            }
        }
    }

    /// Reserve time for the final AX request even when the OS delays a
    /// scheduled wakeup. No recurring timer, polling or sleep assertion.
    private func scheduleProof(at target: DispatchTime, _ work: @escaping @Sendable () -> Void) {
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: queue)
        timer.setEventHandler { [timer] in
            timer.cancel()
            work()
        }
        timer.schedule(deadline: target, leeway: .milliseconds(2))
        timer.activate()
    }

    private func retry(
        _ attempt: @escaping @Sendable (PasteObservation) -> Result,
        reserveLast: Bool = false, finalOnly: Bool = false
    ) {
        guard current else { return finish(false) }
        let result = attempt(self)
        // A responsive editor can queue a paste without changing selection
        // or length. Protect that clipboard until one late read. A mismatch
        // or a secure field is always final.
        guard result == .unchanged, deferredCheck < deadline, .now() < deferredCheck else {
            return finish(result == .observed)
        }
        // A transient cursor change can precede the actual insertion.
        // Allow time for selection AND exact text readback. A slow hint
        // cannot replace either. Limit the number of remaining AX reads.
        let early = !finalOnly && DispatchTime.now() < reservedSendCheck
        let next = early ? reservedSendCheck : finalSendCheck
        if reserveLast, .now() < next, next < sendDeadline,
            lock.withLock({ waiters[.send] != nil })
        {
            scheduleProof(at: next) { [self] in
                guard current else { return finish(false) }
                if .now() < sendDeadline, lock.withLock({ waiters[.send] != nil }) {
                    retry(attempt, reserveLast: early, finalOnly: true)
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
