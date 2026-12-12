import Foundation

/// Tracks the original clipboard across consecutive pastes while we still own it.
public final class PasteRestoration<Snapshot> {
    private var pending: (count: Int, snapshot: Snapshot)?

    public init() {}

    public func original(currentCount: Int, capture: () -> Snapshot) -> Snapshot {
        claim(currentCount: currentCount) ?? capture()
    }

    /// Transfer ownership before cancelling the prior rollback. A failed
    /// replacement must never leave a retained snapshot without a task.
    public func claim(currentCount: Int) -> Snapshot? {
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
        return currentCount == expectedCount ? pending.snapshot : nil
    }
}
