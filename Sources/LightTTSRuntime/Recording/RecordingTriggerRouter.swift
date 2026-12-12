import Foundation

@MainActor
public final class RecordingTriggerRouter {
    private weak var owner: (any RecordingActions)?
    private let scheduler: any RuntimeScheduling
    private let diagnostics: Diagnostics?
    private var pushSession: SessionID?
    private var mouseSession: SessionID?
    private var mouseDownTime: TimeInterval?

    public init(
        recording: any RecordingActions, scheduler: any RuntimeScheduling,
        diagnostics: Diagnostics? = nil
    ) {
        self.diagnostics = diagnostics
        owner = recording
        self.scheduler = scheduler
    }

    public func handle(_ event: ShortcutEvent) {
        guard let recording = owner else { return }
        diagnostics?.observe(event)
        switch event {
        case .toggle:
            switch recording.snapshot.phase {
            case .idle, .done: recording.start(trigger: .toggle)
            case .starting, .processing: recording.cancel()
            case .recording: recording.stop()
            case .error:
                recording.cancel()
                if case .idle = recording.snapshot.phase { recording.start(trigger: .toggle) }
            }
        case .pushDown:
            if case .error = recording.snapshot.phase { recording.cancel() }
            if [.idle, .done].contains(recording.snapshot.phase) {
                recording.start(trigger: .pushToTalk)
                pushSession = recording.snapshot.sessionID
            }
        case .pushUp:
            finishOwned(pushSession)
            pushSession = nil
        case .mouseDown:
            // A cancelled or failed take may never receive its physical mouse-up.
            // Suppress repeats only while that same take still owns the press.
            if let mouseSession, mouseDownTime != nil,
                mouseSession == recording.snapshot.sessionID,
                [.starting, .recording].contains(recording.snapshot.phase)
            {
                return
            }
            mouseDownTime = nil
            mouseSession = nil
            if case .error = recording.snapshot.phase { recording.cancel() }
            if [.idle, .done].contains(recording.snapshot.phase) {
                recording.start(trigger: .mouse)
                mouseSession = recording.snapshot.sessionID
                if mouseSession != nil { mouseDownTime = scheduler.monotonicTime }
            } else if case .recording = recording.snapshot.phase {
                mouseSession = nil
                recording.stop()
            }
        case .mouseUp:
            if let down = mouseDownTime, scheduler.monotonicTime - down >= 0.3 {
                finishOwned(mouseSession)
            }
            mouseSession = nil
            mouseDownTime = nil
        case .cancel:
            switch recording.snapshot.phase {
            case .starting, .recording, .processing, .done, .error: recording.cancel()
            default: break
            }
        }
    }

    private func finishOwned(_ session: SessionID?) {
        guard let recording = owner, let session, recording.snapshot.sessionID == session else {
            return
        }
        switch recording.snapshot.phase {
        case .starting: recording.cancel()
        case .recording: recording.stop()
        default: break
        }
    }
}
