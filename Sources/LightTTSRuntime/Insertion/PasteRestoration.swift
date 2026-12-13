import Foundation

import Foundation

/// Tracks the original clipboard across consecutive pastes while we still own it.
public final class PasteRestoration<Snapshot> {
    private var pending: (count: Int, snapshot: Snapshot)?

    private var unread: (count: Int, deadline: DispatchTime)?

    public init() {}

    /// When a target exposes no text range, posting a key gives no evidence
    /// of when it reads. Give that revision the same grace period as the
    /// last read of an unchanged field. Never infer that insertion succeeded.
    public func protectUnobserved(count: Int, posted: DispatchTime = .now()) {
        unread = (count, posted + PasteObservation.readGrace)
    }

    public func remaining(for count: @autoclosure () -> Int, now: DispatchTime = .now()) -> UInt64?
    {
        guard let unread, unread.deadline > now, unread.count == count() else { return nil }
        return unread.deadline.uptimeNanoseconds - now.uptimeNanoseconds
    }

    public func original(currentCount: Int, capture: () -> Snapshot) -> Snapshot {
        claim(currentCount: currentCount) ?? capture()
    }

    /// Transfer ownership before cancelling the prior rollback. A failed
    /// replacement must never leave a retained snapshot without a task.
    public func claim(currentCount: Int) -> Snapshot? {
        unread = nil
        defer { pending = nil }
        guard let pending, pending.count == currentCount else { return nil }
        return pending.snapshot
    }

    public func published(count: Int, original: Snapshot, restore: Bool) {
        pending = restore ? (count, original) : nil
    }

    public func takeForRestore(expectedCount: Int, currentCount: Int) -> Snapshot? {
        guard let pending, pending.count == expectedCount else { return nil }
        self.pending = nil
        if unread?.count == expectedCount { unread = nil }
        return currentCount == expectedCount ? pending.snapshot : nil
    }
}
