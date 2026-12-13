import Foundation

/// One recording and one cancellable deadline. Callbacks can outlive a timer,
/// including the earlier timer for the same session. Check both identities.
/// Sample arrival is timed independently by InputSession during live capture.
@MainActor
public final class RecordingLifecycle {
    public enum Deadline: Equatable {
        case opening, draining, stalled, disconnected, transcribing, delivering
        case confirmation, copied, error

        var seconds: TimeInterval {
            switch self {
            case .opening: return 30
            case .draining, .stalled, .disconnected: return 3
            case .transcribing: return 330
            case .delivering: return 8
            case .copied: return 1
            case .confirmation: return 0.15
            case .error: return 4
            }
        }
    }

    /// Frozen at Stop, before the converter or a focus lookup can finish.
    /// Wall time is a Library label. It cannot tell how long a take lasted.
    public struct Capture: Sendable {
        public let trigger: RecordingTrigger
        public let autoPaste: Bool
        public let started: Date
        public let elapsed: TimeInterval
    }

    private var intent: (trigger: RecordingTrigger, autoPaste: Bool) = (.toggle, true)
    private var openedAt: (wall: Date, uptime: TimeInterval)?
    public var capture: Capture? {
        guard session.stage == .recording, let openedAt else { return nil }
        return Capture(
            trigger: intent.trigger, autoPaste: intent.autoPaste,
            started: openedAt.wall, elapsed: max(0, clock.monotonicTime - openedAt.uptime))
    }

    private var session = RecordingSession()
    private let clock: any RuntimeScheduling
    private let changed: @MainActor (RecordingPhase) -> Void
    private let expired: @MainActor (Deadline) -> Void
    private var ticket: (any ScheduledCancellation)?
    private var revision: UInt64 = 0
    public private(set) var deadline: Deadline?

    public var generation: Int { session.generation }
    /// Preserve ownership while handling the timeout. The scheduler has
    /// already removed its ticket by the time the controller cleans up.
    public var delivering: Bool { session.stage == .processing && session.claimed }
    public var stage: RecordingSession.Stage { session.stage }
    public var phase: RecordingPhase { session.phase }
    public var snapshot: RecordingSnapshot {
        let snapshot = session.snapshot
        return RecordingSnapshot(
            phase: snapshot.phase, sessionID: snapshot.sessionID,
            startDate: openedAt?.wall, message: snapshot.message)
    }

    public init(
        clock: any RuntimeScheduling,
        changed: @escaping @MainActor (RecordingPhase) -> Void = { _ in },
        expired: @escaping @MainActor (Deadline) -> Void
    ) {
        self.clock = clock
        self.changed = changed
        self.expired = expired
    }

    private func replace(_ next: Deadline?) {
        revision &+= 1
        ticket?.cancel()
        ticket = nil
        deadline = next
        guard let next else { return }
        let id = generation
        let token = revision
        ticket = clock.schedule(after: next.seconds) { [weak self] in
            guard let self, self.generation == id, self.revision == token else { return }
            self.replace(nil)
            self.expired(next)
        }
    }

    /// A synchronous observer can stop the same take or start a new one.
    /// The return value authorizes the caller's *next* effect, such as
    /// starting a device. Announcing the transition alone cannot grant it.
    private func notifyCurrent(_ id: Int) -> Bool {
        let expected = stage
        let stamp = revision
        changed(phase)
        return generation == id && stage == expected && revision == stamp
    }

    public func begin(trigger: RecordingTrigger = .toggle, autoPaste: Bool = true) -> Int? {
        guard let id = session.begin() else { return nil }
        intent = (trigger, autoPaste)
        openedAt = nil
        replace(.opening)
        return notifyCurrent(id) ? id : nil
    }

    public func opened(_ id: Int) -> Bool {
        guard session.advance(.recording, for: id) else { return false }
        openedAt = (clock.wallTime, clock.monotonicTime)
        replace(nil)
        return notifyCurrent(id)
    }

    public func drain(_ id: Int, fault: InputSession.Failure? = nil) -> Bool {
        guard stage == .recording, session.advance(.processing, for: id) else { return false }
        switch fault {
        case .stalled: replace(.stalled)
        case .disconnected: replace(.disconnected)
        default: replace(.draining)
        }
        return notifyCurrent(id)
    }

    public func transcribe(_ id: Int) -> Bool {
        guard generation == id, stage == .processing, deadline == .draining else { return false }
        replace(.transcribing)
        return true
    }

    /// Loading and transcribing share a single budget. A model switch must
    /// never turn a stale preparation into a fresh transcription deadline.
    public func modelStage(_ next: RecordingSession.Stage, for id: Int) -> Bool {
        guard deadline == .transcribing, next == .loading || next == .processing,
            session.advance(next, for: id)
        else { return false }
        return notifyCurrent(id)
    }

    public func claimDelivery(for id: Int) -> Bool {
        guard deadline == .transcribing, session.claimDelivery(for: id) else { return false }
        replace(.delivering)
        return true
    }

    @discardableResult
    public func delivered(_ id: Int, copied: Bool) -> Bool {
        // A transcription-only fixture completes without requesting insertion.
        guard deadline == .delivering || deadline == .transcribing,
            session.advance(.done, for: id)
        else { return false }
        replace(copied ? .copied : .confirmation)
        return notifyCurrent(id)
    }

    public func invalidate(failed: Bool = false) {
        let previous = stage
        openedAt = nil
        session.invalidate(failed: failed)
        replace(failed ? .error : nil)
        if previous != stage { changed(phase) }
    }

    public func preview(_ next: RecordingSession.Stage) {
        openedAt = nil
        session = .preview(next, generation: generation)
        replace(next == .processing ? .transcribing : nil)
        changed(phase)
    }
}
