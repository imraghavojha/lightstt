import Foundation

/// Connect the same runtime owners as AppController. Only the OS ports,
/// the model and the archive sink are replaced. Expected effects are
/// checked separately, by the generated fault and observed ledger.
@MainActor
final class Journey: RecordingActions {
    let clock = TestClock()
    let devices = Devices()
    let engines = Engines()
    let clipboard = Clipboard()
    let gate = MediaGate()
    lazy var input = InputSession(factory: devices, scheduler: clock)
    lazy var live = LiveCapture(
        lifecycle: lifecycle, input: input,
        media: AudioDuckingService(driver: PlaybackPort(self)))
    lazy var service = TranscriptionService(factory: engines, scheduler: clock)
    lazy var insertion = clipboard.service()
    lazy var lifecycle = RecordingLifecycle(
        clock: clock,
        changed: { [weak self] phase in
            guard let self else { return }
            self.service.updateResidency(policy: self.plan.policy, phase: phase)
        }, expired: { [weak self] in self?.expire($0) })
    lazy var processor = TakeProcessor(lifecycle: lifecycle, engine: service, insertion: insertion)
    lazy var router = RecordingTriggerRouter(recording: self, scheduler: clock)
    var snapshot: RecordingSnapshot { lifecycle.snapshot }
    var plan: Take!
    var playback: Playback?
    var stopped: StoppedTake?
    var history = [(HistoryEntry, [Float]?)]()
    var failure: InputSession.Failure?
    var expiration: RecordingLifecycle.Deadline?
    var drains = 0
    var recovery = 0
    var steps = 0
    var delivered = 0
    var started = 0
    var opened = 0
    var advances = 0
    var receipt: SubmissionReceipt?
    var permission: (() -> Void)?

    func advance(_ delta: Double) {
        advances += 1
        clock.advance(delta, includeCancelled: true)
    }
    func expire(_ deadline: RecordingLifecycle.Deadline) {
        switch deadline {
        case .error, .copied, .confirmation: lifecycle.invalidate()
        default:
            expiration = deadline
            retire(failed: true)
        }
    }
    @discardableResult func start(trigger: RecordingTrigger) -> SessionID? {
        Check.require(trigger == plan.trigger, "wrong shortcut")
        guard
            let id = lifecycle.begin(
                trigger: trigger, autoPaste: plan.method != 0 || plan.fault == .cancelFocus)
        else {
            Check.require(false, "start blocked")
            return nil
        }
        started += 1
        service.select(plan.configuration)
        live.start(
            id, deviceUID: plan.selection,
            permission: { [weak self] in
                guard let self else { return false }
                self.permission?()
                return self.plan.fault != .denied
            },
            options: { route in
                DuckingOptions(mode: .pause, increaseMicrophoneVolume: false, input: route.identity)
            }
        ) { [weak self] event in
            guard let self else { return }
            Check.require(self.lifecycle.generation == id, "stale input")
            self.observe(event, id: id)
        }
        return SessionID(generation: UInt64(id))
    }
    func observe(_ event: LiveCapture.Event, id: Int) {
        switch event {
        case .opened(let route):
            Check.require(
                route.device == plan.id && lifecycle.stage == .recording,
                "unverified or obsolete route")
            opened += 1
        case .ready:
            Check.require(playback != nil, "capture became ready without playback ownership")
        case .signal(let route, let signal):
            Check.require(route.device == plan.id && signal == input.signal, "unverified signal")
        case .level, .warning: break
        case .failure(let fault):
            failure = fault
            retire(failed: true)
        case .interrupting(let fault):
            failure = fault
            Check.require(lifecycle.stage == .processing, "fault could not seal input")
        case .interrupted(let fault, _, let began, let audio):
            Check.require(lifecycle.generation == id && failure == fault, "stale interruption")
            Check.require(began == lifecycle.snapshot.startDate, "incorrect start date")
            if let audio, !audio.pcm.samples.isEmpty {
                Check.require(audio.pcm.samples == plan.audio, "lost incomplete audio")
                recovery += 1
            }
            retire(failed: true)
        }
    }
    func stop() {
        let stop = live.seal()!
        let context = stop.context
        Check.require(
            context.trigger == plan.trigger && abs(context.elapsed - plan.duration) < 0.00001,
            "wrong take duration or shortcut")
        let id = stop.id
        let focus = insertion.captureAtStop()
        receipt = focus.receipt
        let finished = live.finish(stop, prepare: { plan.configuration }) {
            [weak self] configuration, captured in
            guard let self else { return }
            self.drains += 1
            Check.require(self.lifecycle.generation == id, "stale drain accepted")
            guard let captured else {
                Check.require(false, "capture missing")
                return
            }
            let samples = captured.pcm.samples
            Check.require(
                captured.deviceUID == self.plan.selection && samples == self.plan.audio, "bad take")
            if AudioProcessing.recordingError(
                samples: samples, duration: context.elapsed,
                pushToTalk: context.trigger == .pushToTalk) != nil
            {
                self.retire(failed: true)
                return
            }
            Check.require(self.stopped == nil, "second or late drain")
            let request = ModelSession.Request(
                model: .init(name: configuration.modelID), configuration: configuration)
            self.stopped = StoppedTake(
                request: request, focus: focus,
                autoPaste: context.autoPaste,
                inputName: "fixture", started: context.started,
                processingStart: ProcessInfo.processInfo.systemUptime,
                samples: captured.pcm, archiveAudio: captured.pcm, timingGap: captured.timingGap
            ) { [weak self] item, raw in self?.history.append((item, raw?.samples)) }
        }
        Check.require(finished, "stop lost")
    }
    func cancel() { retire(failed: false) }
    func retire(failed: Bool) {
        live.cancel()
        processor.retire(recover: failed)
        stopped = nil
        lifecycle.invalidate(failed: failed)
    }
    func process(_ take: StoppedTake) async {
        let id = lifecycle.generation
        if plan.fault == .newerClipboard { clipboard.changes += 1 }
        if plan.fault == .cancelLoading {
            service.invalidate(modelID: nil)
            engines.loading = { [weak self] in self?.router.handle(.cancel) }
        }
        clipboard.focus = { [weak self] in
            if self?.plan.fault == .cancelFocus { self?.router.handle(.cancel) }
        }
        engines.inFlight = { [weak self] in
            guard let self else { return }
            self.service.select(self.plan.next)
            if self.plan.fault == .lateHelper {
                self.advance(331)
            } else if self.plan.fault == .cancelInference {
                self.router.handle(.cancel)
            }
        }
        let task = processor.submit(take, for: id, fixtureOnly: false) { [self] result in
            switch result {
            case .success(.completed(let effect)):
                let copy = plan.fault == .success
                Check.require(
                    effect.delivery == (copy ? .copied : .historyOnly), "unexpected delivery")
                Check.require(lifecycle.delivered(id, copied: copy), "unowned delivery")
                delivered += 1
                stopped = nil
            case .failure(_, let recovered):
                Check.require(
                    plan.fault == .brokenHelper && recovered, "unexpected processing failure")
                retire(failed: true)
            default: Check.require(false, "lost transcript")
            }
        }
        Check.require(task != nil, "second or late drain")
        let duplicate = processor.submit(take, for: id, fixtureOnly: false) { _ in
            Check.require(false, "duplicate completion")
        }
        Check.require(duplicate == nil, "duplicate processing accepted")
        await task?.value
        engines.loading = nil
        engines.inFlight = nil
        clipboard.focus = nil
        Check.require(!take.retire(recover: true), "repeat retirement")
        Check.require(!lifecycle.claimDelivery(for: id), "repeated reply claimed")
    }
}
