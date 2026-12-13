import Foundation

@MainActor
public final class RecordingTriggerRouter {
    private weak var owner: (any RecordingActions)?
    private let scheduler: any RuntimeScheduling
    private let diagnostics: Diagnostics?
    // Install the contact before asking for a recording. Keep only its
    // returned ID, never whichever session happens to be current afterward.
    // A nested release marks this same contact and can then drop the slot.
    private final class Press {
        let down: TimeInterval
        var session: SessionID?
        var finishRequested = false

        init(at time: TimeInterval) { down = time }
    }
    private var push: Press?
    private var mouse: Press?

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
                let press = Press(at: scheduler.monotonicTime)
                push = press
                press.session = recording.start(trigger: .pushToTalk)
                if press.finishRequested { finishOwned(press.session) }
            }
        case .pushUp:
            let press = push
            push = nil
            release(press)
        case .mouseDown:
            // A cancelled or failed take may never receive its physical mouse-up.
            // Suppress repeats only while that same take still owns the press.
            if let mouseSession = mouse?.session,
                mouseSession == recording.snapshot.sessionID,
                [.starting, .recording].contains(recording.snapshot.phase)
            {
                return
            }
            mouse = nil
            let pressedAt = scheduler.monotonicTime
            if case .error = recording.snapshot.phase { recording.cancel() }
            if [.idle, .done].contains(recording.snapshot.phase) {
                let press = Press(at: pressedAt)
                mouse = press
                press.session = recording.start(trigger: .mouse)
                if press.finishRequested { finishOwned(press.session) }
            } else if case .recording = recording.snapshot.phase {
                recording.stop()
            }
        case .mouseUp:
            let press = mouse
            mouse = nil
            if let press, scheduler.monotonicTime >= press.down + 0.3 {
                release(press)
            }
        case .cancel:
            switch recording.snapshot.phase {
            case .starting, .recording, .processing, .done, .error: recording.cancel()
            default: break
            }
        }
    }

    private func release(_ press: Press?) {
        guard let press else { return }
        press.finishRequested = true
        finishOwned(press.session)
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
