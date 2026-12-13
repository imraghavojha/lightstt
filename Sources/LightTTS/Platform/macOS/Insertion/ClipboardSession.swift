import AppKit
import LightTTSRuntime

/// Coordinates the clipboard change count, its rollback and the stop-time ticket.
/// Only the original publisher can restore. A second paste inherits the original
/// clipboard while a user copy or a copy-only take supersedes it.
@MainActor
final class ClipboardSession: TranscriptClipboard {
    static let shared = ClipboardSession(board: .general)
    struct Capture {
        fileprivate let count: Int
        fileprivate let original: Snapshot?
    }
    /// Values remain the verification oracle. Build the writer before
    /// replacing the original, including every custom or private type.
    /// AppKit can attach a writer to a pasteboard only once.
    fileprivate struct Snapshot {
        typealias Item = [(NSPasteboard.PasteboardType, Data)]
        let values: [Item]
        let prepared: [NSPasteboardItem]
        static func prepare(_ values: [Item]) -> [NSPasteboardItem]? {
            var items = [NSPasteboardItem]()
            for values in values {
                let item = NSPasteboardItem()
                for (type, data) in values {
                    guard item.setData(data, forType: type) else { return nil }
                }
                items.append(item)
            }
            return items
        }
    }

    private let board: NSPasteboard
    private let restoration = PasteRestoration<Snapshot>()
    private var restored: (from: Int, to: Int)?
    private var task: Task<Void, Never>?
    private weak var previous: SubmissionReceipt?
    private var handingOff = false
    private let delay: UInt64

    init(board: NSPasteboard, delay: UInt64 = 810_000_000) {
        self.board = board
        self.delay = delay
    }

    func postedWithoutRange(revision: Int) {
        restoration.protectUnobserved(count: revision)
    }

    func prepareForDelivery() async {
        if let grace = restoration.remaining(for: board.changeCount) {
            handingOff = true
            try? await Task.sleep(nanoseconds: grace)
            return
        }
        guard let previous, previous.awaitingPaste else { return }
        handingOff = true
        await previous.waitBeforeNextWrite()
    }

    func receipt() -> SubmissionReceipt {
        let initial = board.changeCount
        return SubmissionReceipt { [weak self] in
            guard let self else { return false }
            let current = self.board.changeCount
            return current == initial
                || (self.restored?.from == initial && self.restored?.to == current)
        }
    }

    /// Materializing promised data can block. Do this on the paste worker
    /// and reject partial snapshots before touching the user's clipboard.
    nonisolated static func capture(_ board: NSPasteboard, restore: Bool) throws -> Capture {
        let count = board.changeCount
        guard restore else { return Capture(count: count, original: nil) }
        // AppKit returns nil for a failed read and an empty array for a
        // successful read with no items. Never replace an unknown original.
        guard let items = board.pasteboardItems else { throw FocusError.clipboardUnavailable }
        let original: [Snapshot.Item] = try items.map { item in
            let types = item.types
            guard !types.isEmpty else { throw FocusError.clipboardUnavailable }
            return try types.map { type in
                // Release AppKit’s temporary objects before materializing the next type.
                try autoreleasepool {
                    guard let data = item.data(forType: type) else {
                        throw FocusError.clipboardUnavailable
                    }
                    return (type, data)
                }
            }
        }
        guard let prepared = Snapshot.prepare(original) ?? Snapshot.prepare(original) else {
            throw FocusError.clipboardUnavailable
        }
        guard count == board.changeCount else { throw FocusError.superseded }
        return Capture(count: count, original: Snapshot(values: original, prepared: prepared))
    }

    func write(_ text: String, allowClipboardHistory: Bool) throws {
        try write(text, allowClipboardHistory: allowClipboardHistory, for: receipt())
    }

    func write(_ text: String, allowClipboardHistory: Bool, for receipt: SubmissionReceipt) throws {
        let current = try Self.capture(board, restore: false)
        try publish(
            text, allowClipboardHistory: allowClipboardHistory, capture: current, receipt: receipt)
    }

    @discardableResult
    func publish(
        _ text: String, allowClipboardHistory: Bool, capture: Capture,
        receipt: SubmissionReceipt? = nil
    ) throws -> Int {
        let item = try preparedTranscriptItem(text, allowClipboardHistory: allowClipboardHistory)
        guard board.changeCount == capture.count, receipt?.mayPublish() != false,
            !handingOff
                || (previous?.awaitingPaste != true
                    && restoration.remaining(for: capture.count) == nil)
        else {
            throw FocusError.superseded
        }
        let saved = restoration.claim(currentCount: capture.count) ?? capture.original
        task?.cancel()
        task = nil
        restored = nil
        let cleared = board.clearContents()
        guard board.changeCount == cleared, board.writeObjects([item]) else {
            if let saved, board.changeCount == cleared {
                restore(saved, expected: cleared, owner: receipt?.attempt)
            }
            throw FocusError.superseded
        }
        // clearContents returns our ownership revision. Writing representations
        // does not change it. A later revision belongs to another publisher,
        // even if that publisher copied exactly the same string.
        let count = board.changeCount
        guard count == cleared, let actual = board.string(forType: .string),
            actual.utf8.elementsEqual(text.utf8),
            board.changeCount == count
        else {
            // A failed read at our own revision is not a takeover. Do not leave
            // a transient transcript behind, including after two rapid pastes.
            if let saved, board.changeCount == cleared {
                restore(saved, expected: cleared, owner: receipt?.attempt)
            }
            throw FocusError.superseded
        }
        Diagnostics.shared.record(.clipboardVerified, attempt: receipt?.attempt)
        previous = receipt
        handingOff = false
        guard capture.original != nil, let saved else { return count }
        restoration.published(count: count, original: saved, restore: true)
        task = Task { [weak self, delay] in
            do { try await Task.sleep(nanoseconds: delay) } catch { return }
            guard let self else { return }
            // A queued Command-V may still be blocked inside the editor. Let its
            // bounded readback settle before replacing the pasteboard contents.
            if self.board.changeCount == count {
                if let grace = self.restoration.remaining(for: count) {
                    do { try await Task.sleep(nanoseconds: grace) } catch { return }
                } else {
                    await receipt?.waitBeforeRestore()
                }
                // Let an already waiting delivery inherit the original. Keep
                // rollback bounded even if the next delivery fails or cancels.
                if self.handingOff, !Task.isCancelled {
                    do { try await Task.sleep(nanoseconds: delay) } catch { return }
                }
            }
            guard !Task.isCancelled else { return }
            self.task = nil
            guard
                let original = self.restoration.takeForRestore(
                    expectedCount: count, currentCount: self.board.changeCount)
            else {
                Diagnostics.shared.record(.clipboardSuperseded, attempt: receipt?.attempt)
                return
            }
            self.restore(original, expected: count, owner: receipt?.attempt)
        }
        return count
    }

    private func restore(_ snapshot: Snapshot, expected: Int, owner: Diagnostics.Attempt?) {
        Diagnostics.shared.trace(.clipboardRestoreRequested, attempt: owner)
        var revision = expected
        for attempt in 0...1 {
            let next = attempt == 0 ? snapshot.prepared : Snapshot.prepare(snapshot.values)
            guard let items = next else { break }
            guard board.changeCount == revision else {
                Diagnostics.shared.record(.clipboardSuperseded, attempt: owner)
                return
            }
            revision = board.clearContents()
            guard board.changeCount == revision else {
                Diagnostics.shared.record(.clipboardSuperseded, attempt: owner)
                return
            }
            if items.isEmpty || board.writeObjects(items) {
                if verified(snapshot, at: revision) {
                    restored = (expected, revision)
                    Diagnostics.shared.record(.clipboardRestored, attempt: owner)
                    return
                }
            }
            // A failed write can leave a partly populated pasteboard. Only
            // our own revision permits a single replay of the original.
            guard board.changeCount == revision else {
                Diagnostics.shared.record(.clipboardSuperseded, attempt: owner)
                return
            }
        }
        Diagnostics.shared.trace(.clipboardRestoreFailed, attempt: owner)
        Diagnostics.shared.record(.clipboardConflict, attempt: owner)
    }

    private func verified(_ snapshot: Snapshot, at revision: Int) -> Bool {
        guard board.changeCount == revision, let written = board.pasteboardItems,
            written.count == snapshot.values.count
        else { return false }
        for (item, values) in zip(written, snapshot.values) {
            for (kind, original) in values {
                guard autoreleasepool(invoking: { item.data(forType: kind) == original }) else {
                    return false
                }
            }
        }
        return board.changeCount == revision
    }

    func finish() async { await task?.value }
}
