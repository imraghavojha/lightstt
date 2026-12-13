import Foundation

/// Force synchronous restarts at boundaries that are difficult to hit by
/// sending a second shortcut from outside a process.
@MainActor
private final class HandoffMedia: AudioDuckingDriver {
    var began = 0
    var ended = 0
    var oldReply: (@Sendable (String?) -> Void)?
    var onBegin: (() -> Void)?
    func begin(options: DuckingOptions, completion: @escaping @Sendable (String?) -> Void) {
        Check.require(began == ended, "overlapping media owners")
        began += 1
        if oldReply == nil { oldReply = completion }
        onBegin?()
    }
    func end() {
        Check.require(began == ended + 1, "unpaired media restoration")
        ended += 1
    }
    func waitForRestoration() async {}
}

@MainActor
private final class Handoff {
    enum At: CaseIterable {
        case beforePermission, opening, options, beginningMedia, focus, claimingModel, interrupt
    }

    private let devices = Devices()
    private let driver = HandoffMedia()
    private let clock = TestClock()
    private lazy var input = InputSession(factory: devices, scheduler: clock)
    private lazy var session = RecordingLifecycle(clock: clock) { _ in
        Check.require(false, "deadline leaked across handoff")
    }
    private lazy var live = LiveCapture(
        lifecycle: session, input: input, media: AudioDuckingService(driver: driver))
    private var replaced = false
    private var retired: InputPort?
    private var ready = 0
    private let at: At

    init(_ at: At) {
        self.at = at
        var plan = Plan(seed: 37)
        devices.take = plan.draws().last!
        driver.onBegin = { [weak self] in self?.reenter(.beginningMedia) }
    }
    private func reenter(_ point: At) {
        guard point == at, !replaced else { return }
        replaced = true
        retired = devices.current
        live.cancel()
        session.invalidate()
        start()
    }

    private func start() {
        let id = session.begin()!
        reenter(.beforePermission)
        live.start(
            id, deviceUID: devices.take.selection,
            permission: { [weak self] in
                Check.require(self?.session.generation == id, "permission for a superseded take")
                return true
            },
            options: { [weak self] route in
                Check.require(self?.session.generation == id, "options for a superseded take")
                self?.reenter(.options)
                return DuckingOptions(
                    mode: .pause, increaseMicrophoneVolume: false, input: route.identity)
            }
        ) { [weak self] event in
            guard let self else { return }
            Check.require(session.generation == id, "event for a replaced recording")
            switch event {
            case .opened: reenter(.opening)
            case .ready: ready += 1
            case .interrupting: reenter(.interrupt)
            case .level, .signal: break
            default: Check.require(false, "superseded failure or warning")
            }
        }
    }

    func run() async {
        devices.attempts = 3
        start()
        await Check.until("initial recording stuck") { ready > 0 }
        switch at {
        case .focus, .claimingModel:
            let stop = live.seal()!
            reenter(.focus)
            let accepted = live.finish(
                stop,
                prepare: {
                    reenter(.claimingModel)
                }
            ) { _, _ in Check.require(false, "late capture stolen") }
            Check.require(!accepted, "stale drain authorized")
        case .interrupt:
            devices.current!.disconnect!()
        default: break
        }
        await Check.until("restart never opened") { replaced && session.stage == .recording }
        retired?.replay()
        if driver.began > 1 { driver.oldReply?("late") }
        await Task.yield()
        let afterReady = [.focus, .claimingModel, .interrupt].contains(at)
        Check.require(ready == (afterReady ? 2 : 1), "stale ready cue")
        Check.require(
            driver.began == (afterReady || at == .beginningMedia ? 2 : 1), "media owner count")
        Check.require(driver.began == driver.ended + 1, "new media ended by old stop")
        Check.require(
            devices.current?.finishes == 0 && input.route != nil, "replacement microphone closed")
        Check.require(
            retired == nil || retired?.finishes == 1, "original microphone not retired once")
        live.cancel()
        session.invalidate()
        clock.advance(400, includeCancelled: true)
        Check.require(driver.began == driver.ended, "leaked media ownership")
    }
}

@MainActor
func verifyCaptureHandoffs() async {
    for point in Handoff.At.allCases {
        await Handoff(point).run()
    }
    let clock = TestClock()
    var invalidate: () -> Void = {}
    let session = RecordingLifecycle(
        clock: clock, changed: { if $0 == .starting { invalidate() } },
        expired: { _ in Check.require(false, "obsolete open expired") })
    invalidate = { [weak session] in session?.invalidate() }
    Check.require(session.begin() == nil && session.stage == .idle, "late authorization")
    clock.advance(35, includeCancelled: true)
    print("PASS seven synchronous input, media and drain restarts")
}
