import Foundation

public protocol TextTarget: AnyObject, Sendable {
    func paste(
        _ text: String, restoreClipboard: Bool, allowClipboardHistory: Bool, isCurrent: () -> Bool)
        throws
    func sendReturn(isCurrent: () -> Bool) async throws
}

public struct FocusResult: Sendable {
    public let target: (any TextTarget)?
    public let disposition: FocusDisposition
    public init(target: (any TextTarget)?, disposition: FocusDisposition) {
        self.target = target
        self.disposition = disposition
    }
}

/// Firing this receipt records the irreversible side effect before the main
/// actor can process a cancellation. A posted event does not prove target acceptance.
@MainActor public final class SubmissionReceipt {
    public nonisolated let attempt = Diagnostics.shared.currentAttempt()
    public private(set) var submitted = false
    private var attempting = false

    func beginAttempt() -> Bool {
        guard !submitted, !attempting else { return false }
        attempting = true
        return true
    }

    func endAttempt() { attempting = false }

    public var onSubmit: (() -> Void)?
    public let mayPublish: @MainActor () -> Bool
    public init(mayPublish: @escaping @MainActor () -> Bool = { true }) {
        self.mayPublish = mayPublish
    }
    private var observation: PasteObservation?
    public func observedPaste() async -> Bool {
        guard submitted, let observation else { return false }
        return await observation.confirmation()
    }

    public var awaitingPaste: Bool { observation?.current == true }

    // One bounded readback can outlive several cancelled and restarted
    // writers. Share its single next-write waiter. Cancelling one writer
    // cannot release the next one or cancel the editor's readback.
    private var writeBarrier: Task<Void, Never>?

    public func waitBeforeNextWrite() async {
        guard let observation, observation.current else { return }
        if let writeBarrier { return await writeBarrier.value }
        let barrier = Task { await observation.waitBeforeNextWrite() }
        writeBarrier = barrier
        await barrier.value
        writeBarrier = nil
    }

    public func waitBeforeRestore() async {
        await observation?.waitBeforeRestore()
    }

    public func confirmedReturnDeadline() async -> DispatchTime? {
        await observation?.confirmedReturnDeadline()
    }

    public func submit(observing observation: PasteObservation? = nil) {
        guard !submitted else { return }
        self.observation = observation
        submitted = true
        onSubmit?()
        onSubmit = nil
    }
}

/// A stop-time capture that can complete asynchronously.
@MainActor
public struct FocusTicket {
    private let resolve: @MainActor () async -> FocusResult
    public let receipt: SubmissionReceipt
    public let shiftHeldAtStop: Bool
    public init(
        shiftHeldAtStop: Bool = false, receipt: SubmissionReceipt? = nil,
        resolve: @escaping @MainActor () async -> FocusResult
    ) {
        self.receipt = receipt ?? SubmissionReceipt()
        self.shiftHeldAtStop = shiftHeldAtStop
        self.resolve = resolve
    }
    public func result() async -> FocusResult {
        await resolve()
    }
}

public struct InsertionOutcome: Equatable, Sendable {
    public enum Delivery: Equatable, Sendable {
        case delivered, posted, copied, historyOnly, skipped
    }
    public let delivery: Delivery
    public let warning: String?
    public init(delivery: Delivery, warning: String? = nil) {
        self.delivery = delivery
        self.warning = warning
    }
}

@MainActor
public protocol InsertionServicing: AnyObject {
    func captureAtStop() -> FocusTicket
    func deliver(
        _ text: String, to focus: FocusTicket, autoPaste: Bool,
        isCurrent: @escaping @MainActor () -> Bool
    ) async -> InsertionOutcome
}

@MainActor
public protocol FocusCapturing {
    func captureAtStop() -> FocusTicket
}

@MainActor
public protocol TranscriptClipboard {
    /// A prior Command-V can still be waiting for the published value.
    func prepareForDelivery() async
    func write(_ text: String, allowClipboardHistory: Bool) throws

    /// A system clipboard can call another process while preparing a write.
    /// Its adapter must revalidate this ticket at the last ownership check.
    func write(_ text: String, allowClipboardHistory: Bool, for receipt: SubmissionReceipt) throws
}

public extension TranscriptClipboard {
    func prepareForDelivery() async {}

    /// The service has already checked this ticket for synchronous sinks.
    func write(_ text: String, allowClipboardHistory: Bool, for receipt: SubmissionReceipt) throws {
        try write(text, allowClipboardHistory: allowClipboardHistory)
    }
}
