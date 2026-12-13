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
    fileprivate typealias Snapshot = [[(NSPasteboard.PasteboardType, Data)]]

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
        let original: Snapshot = try items.map { item in
            let types = item.types
            guard !types.isEmpty else { throw FocusError.clipboardUnavailable }
            return try types.map { type in
                guard let data = item.data(forType: type) else {
                    throw FocusError.clipboardUnavailable
                }
                return (type, data)
            }
        }
        guard count == board.changeCount else { throw FocusError.superseded }
        return Capture(count: count, original: original)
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
                restore(saved, expected: cleared)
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
                restore(saved, expected: cleared)
            }
            throw FocusError.superseded
        }
        Diagnostics.shared.record(.clipboardVerified)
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
                Diagnostics.shared.record(.clipboardSuperseded)
                return
            }
            self.restore(original, expected: count)
        }
        return count
    }

    private func restore(_ snapshot: Snapshot, expected: Int) {
        var items = [NSPasteboardItem]()
        for values in snapshot {
            let item = NSPasteboardItem()
            for (type, data) in values {
                guard item.setData(data, forType: type) else {
                    Diagnostics.shared.record(.clipboardConflict)
                    return
                }
            }
            items.append(item)
        }
        guard board.changeCount == expected else {
            Diagnostics.shared.record(.clipboardSuperseded)
            return
        }
        let cleared = board.clearContents()
        guard board.changeCount == cleared, items.isEmpty || board.writeObjects(items) else {
            Diagnostics.shared.record(.clipboardConflict)
            return
        }
        let count = board.changeCount
        guard count == cleared, let written = board.pasteboardItems,
            written.count == snapshot.count,
            zip(written, snapshot).allSatisfy({ item, values in
                values.allSatisfy { item.data(forType: $0.0) == $0.1 }
            }), count == board.changeCount
        else {
            Diagnostics.shared.record(.clipboardConflict)
            return
        }
        restored = (expected, count)
        Diagnostics.shared.record(.clipboardRestored)
    }

    func finish() async { await task?.value }
}
