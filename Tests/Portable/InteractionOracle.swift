import Foundation

/// Replays actual router and lifecycle decisions against a separate specification.
/// Every trace includes a fresh, successful dictation after all injected faults.
enum Interaction: UInt8, CaseIterable {
    case toggle, push, release, pressMouse, releaseMouse, escape
    case ready, deny, unplug, loading, loaded, helperExit, timeout
    case reply, lateReply, lateOpen, cancelAtFocus, newerClipboard, writeFailed
    case shortWait, longWait, repeatReply, directCancel

    var shortcut: ShortcutEvent? {
        switch self {
        case .toggle: return .toggle
        case .push: return .pushDown
        case .release: return .pushUp
        case .pressMouse: return .mouseDown
        case .releaseMouse: return .mouseUp
        case .escape: return .cancel
        default: return nil
        }
    }
}

private struct Expected {
    enum Phase: String {
        case idle, starting, recording, processing, loading, done, error
    }
    private(set) var phase = Phase.idle
    private var origin: Interaction?
    private var held: Int?
    private var ticks = 0
    private(set) var starts = 0
    private(set) var stops = 0
    private(set) var history: [Int] = []
    private(set) var copies: [Int] = []

    private mutating func start(_ trigger: Interaction) {
        origin = trigger
        held = trigger == .pressMouse ? ticks : nil
        phase = .starting
        starts += 1
    }

    private mutating func stop() {
        phase = .processing
        stops += 1
    }

    mutating func apply(_ action: Interaction) {
        switch action {
        case .shortWait: ticks += 1
        case .longWait: ticks += 10
        case .directCancel, .escape: phase = .idle
        case .push, .toggle, .pressMouse:
            if [.idle, .done, .error].contains(phase) {
                start(action)
            } else if phase == .recording {
                if action == .toggle || (action == .pressMouse && held == nil) { stop() }
            } else if action == .toggle {
                phase = .idle
            }
        case .release, .releaseMouse:
            let push = action == .release && origin == .push
            let mouse = action == .releaseMouse && held.map { ticks - $0 >= 10 } == true
            if action == .releaseMouse { held = nil }
            if push || mouse {
                if phase == .recording { stop() } else if phase == .starting { phase = .idle }
            }
        case .ready:
            if phase == .starting { phase = .recording }
        case .deny:
            if phase == .starting { phase = .error }
        case .unplug:
            if phase == .recording { phase = .error }
        case .loading:
            if phase == .processing { phase = .loading }
        case .loaded:
            if phase == .loading { phase = .processing }
        case .timeout, .helperExit:
            if [.starting, .loading, .processing].contains(phase) { phase = .error }
        case .reply, .newerClipboard, .writeFailed, .cancelAtFocus:
            guard phase == .processing else { return }
            if action == .cancelAtFocus {
                phase = .idle
            } else {
                if action == .reply { copies.append(starts) }
                history.append(starts)
                phase = .done
            }
        case .lateReply, .lateOpen, .repeatReply: break
        }
    }
}

@MainActor
private final class Subject: RecordingActions, TranscriptClipboard, FocusCapturing {
    let clock = TestClock()
    private var session = RecordingSession()
    private lazy var router = RecordingTriggerRouter(recording: self, scheduler: clock)
    private var trigger = Interaction.reply
    private var prior = -1
    private var replied = -1
    private var starts = 0
    private var stops = 0
    private var history: [Int] = []
    private var copies: [Int] = []
    private var wrongContent = false
    private func makeService() -> InsertionService {
        InsertionService(
            focus: self, clipboard: self,
            options: {
                InsertionOptions(
                    simulateTyping: false, sendOnShift: false, restoreClipboard: false,
                    allowClipboardHistory: false)
            }, accessibilityGranted: { true }, shiftHeld: { false })
    }
    var snapshot: RecordingSnapshot { session.snapshot }

    @discardableResult func start(trigger: RecordingTrigger) -> SessionID? {
        prior = session.generation
        guard session.begin() != nil else { return nil }
        starts += 1
        return session.snapshot.sessionID
    }
    func stop() {
        if session.advance(.processing, for: session.generation) { stops += 1 }
    }
    func cancel() { session.invalidate() }

    private var expectedText: String { "take \(starts) 🏳️‍🌈 — 第\(starts)篇\nend" }

    func captureAtStop() -> FocusTicket {
        let receipt = SubmissionReceipt(mayPublish: { self.trigger != .newerClipboard })
        receipt.onSubmit = { [weak self, starts] in self?.history.append(starts) }
        return FocusTicket(receipt: receipt) {
            if self.trigger == .cancelAtFocus { self.cancel() }
            return FocusResult(target: nil, disposition: .unavailable)
        }
    }

    func write(_ text: String, allowClipboardHistory: Bool) throws {
        if trigger == .writeFailed { throw CocoaError(.fileWriteUnknown) }
        if text.utf8.elementsEqual(expectedText.utf8) == false { wrongContent = true }
        copies.append(starts)
    }

    private func submit(_ token: Int, _ action: Interaction) async {
        guard session.claimDelivery(for: token) else { return }
        replied = token
        trigger = action
        let service = makeService()
        let target = service.captureAtStop()
        let result = await service.deliver(expectedText, to: target, autoPaste: true) {
            self.session.generation == token
        }
        if result.delivery != .skipped {
            target.receipt.submit()
            target.receipt.submit()
            session.advance(.done, for: token)
        }
    }

    func mismatch(_ expected: Expected) -> String? {
        if session.stage.rawValue != expected.phase.rawValue { return "lifecycle" }
        if starts != expected.starts || stops != expected.stops { return "shortcut" }
        if copies != expected.copies { return "clipboard" }
        if expected.history != history { return "history" }
        if wrongContent { return "content" }
        return nil
    }

    func apply(_ action: Interaction) async {
        if let shortcut = action.shortcut {
            router.handle(shortcut)
            return
        }
        let token = session.generation
        switch action {
        case .shortWait: clock.advance(1.0 / 32)
        case .longWait: clock.advance(10.0 / 32)
        case .ready: session.advance(.recording, for: token)
        case .loading: session.advance(.loading, for: token)
        case .loaded:
            if session.stage == .loading { session.advance(.processing, for: token) }
        case .lateOpen: session.advance(.recording, for: prior)
        case .lateReply: await submit(prior, action)
        case .repeatReply: await submit(replied, action)
        case .reply, .cancelAtFocus, .newerClipboard, .writeFailed:
            await submit(token, action)
        case .deny:
            if session.stage == .starting { session.invalidate(failed: true) }
        case .unplug:
            if session.stage == .recording { session.invalidate(failed: true) }
        case .timeout, .helperExit:
            switch session.stage {
            case .loading, .processing, .starting: session.invalidate(failed: true)
            default: break
            }
        case .directCancel: cancel()
        default: preconditionFailure("unknown event")
        }
    }
}

@MainActor
enum Replay {
    static let recover: [Interaction] = [.escape, .toggle, .ready, .toggle, .reply]

    static func run(_ steps: [Interaction]) async -> String? {
        let subject = Subject()
        var expected = Expected()
        for action in steps {
            expected.apply(action)
            await subject.apply(action)
            if let mismatch = subject.mismatch(expected) { return mismatch }
        }
        return nil
    }

    static func minimize(_ steps: [Interaction], failure: String) async -> [Interaction] {
        var kept = steps
        var width = max(1, steps.count / 2)
        while width > 0 {
            var index = 0
            while index + width <= kept.count {
                var trial = kept
                trial.removeSubrange(index..<(index + width))
                if await run(trial) == failure { kept = trial } else { index += 1 }
            }
            width /= 2
        }
        return kept
    }

    static func verify(_ steps: [Interaction], seed: Int) async {
        if let reason = await run(steps) {
            let minimal = await minimize(steps, failure: reason)
            let code = minimal.map { String($0.rawValue) }.joined(separator: ",")
            fatalError(
                "oracle \(reason) seed \(seed) steps \(minimal), scripts/portable.sh --trace \(code)"
            )
        }
    }
}
