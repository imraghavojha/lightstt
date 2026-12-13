import Foundation

@MainActor
private final class Attachment: RoutedCaptureDriver {
    let object: UInt32
    let uid: String
    var active: UInt32
    var early: Float?
    var level: (@Sendable (Float) -> Void)?
    var disconnected: (@Sendable () -> Void)?
    var stops = 0
    var opens = 0
    var interrupted = false
    var publishingProfile = false

    init(_ object: UInt32, _ uid: String) {
        self.object = object
        self.active = object
        self.uid = uid
    }

    func start(deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void) throws {
        preconditionFailure("file path must not be used to test device routing")
    }

    func open(
        deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void,
        disconnected: @escaping @Sendable () -> Void
    ) async throws -> InputRoute {
        opens += 1
        if publishingProfile { throw CaptureServiceError.awaitingInputStream }
        self.disconnected = disconnected
        level = onLevel
        guard let lease = RouteIdentity(selection: deviceUID, device: object, uid: uid),
            lease.matches(
                active: active, uid: uid, alive: true, hasInput: true, systemDefault: object)
        else { throw CaptureServiceError.routeUnavailable }
        if let early {
            onLevel(early)
            await withCheckedContinuation { c in Task { @MainActor in c.resume() } }
        }
        return InputRoute(device: object, name: "test")
    }

    func stop() -> PCM16k {
        stops += 1
        precondition(stops == 1, "driver stopped twice")
        return PCM16k(samples: [0.25, -0.5])
    }
}

@MainActor
private final class InputRig: CaptureDriverFactory {
    var devices: [Attachment] = []
    var failures: [InputSession.Failure] = []
    var routes: [UInt32] = []
    var signals: [InputHealth.Signal] = []
    var levels = 0

    var changes: [(@MainActor () -> Void, TestClock.Ticket)] = []
    var compatible = 0
    func makeDriver() -> any CaptureDriver { devices.removeFirst() }
    func makeRetryDriver() -> any CaptureDriver {
        compatible += 1
        return makeDriver()
    }

    func onInputReady(_ uid: String, _ ready: @escaping @MainActor () -> Void) -> (
        any ScheduledCancellation
    )? {
        precondition(uid == "attached")
        let ticket = TestClock.Ticket()
        changes.append((ready, ticket))
        return ticket
    }

    func receive(_ event: InputSession.Event) {
        switch event {
        case .opened(let route): routes.append(route.device)
        case .signal(let signal): signals.append(signal)
        case .level: levels += 1
        case .failure(let failure): failures.append(failure)
        }
    }
}

@MainActor
func checkInputScenarios() async {
    await changingProfile()
    await queuedMeter()
    await restartFromSignal()
    let pinned = RouteIdentity(selection: "A", device: 3, uid: "A")!
    let follow = RouteIdentity(selection: "", device: 3, uid: "A")!
    precondition(RouteIdentity(selection: "B", device: 3, uid: "A") == nil)
    precondition(RouteIdentity(selection: "", device: 0, uid: "A") == nil)
    for route in [pinned, follow] {
        for bits in 0..<32 {
            let actual = route.matches(
                active: bits & 1 == 0 ? 3 : 2, uid: bits & 2 == 0 ? "A" : "B",
                alive: bits & 4 == 0, hasInput: bits & 8 == 0,
                systemDefault: bits & 16 == 0 ? 3 : 2)
            let accepted = bits == 0 || (bits == 16 && !route.followsDefault)
            precondition(actual == accepted, "wrong microphone accepted")
        }
    }

    let rig = InputRig()
    let clock = TestClock()
    let session = InputSession(factory: rig, scheduler: clock, diagnostics: Diagnostics())
    session.start(deviceUID: "", permission: { false }, observe: rig.receive)
    await settle({ rig.failures == [.denied] }, "permission denied not reported")
    var pending: CheckedContinuation<Bool, Never>?
    session.start(
        deviceUID: "",
        permission: {
            await withCheckedContinuation { pending = $0 }
        }, observe: rig.receive)
    await settle({ pending != nil }, "permission prompt missing")
    session.cancel()
    let failed = Attachment(4, "B")
    failed.active = 3
    let bt = Attachment(4, "B")
    bt.early = 0
    rig.devices = [failed, bt]
    session.start(deviceUID: "B", permission: { true }, observe: rig.receive)
    pending?.resume(returning: true)
    await settle({ failed.stops == 1 && !clock.jobs.isEmpty }, "route retry not armed")
    precondition(session.route == nil && rig.routes.isEmpty, "unverified route announced")
    clock.advance(0.2)
    await settle({ rig.signals == [.silent] }, "early silent samples lost")
    precondition(rig.routes == [4] && session.signal == .silent)
    precondition(rig.compatible == 1, "failed capture path repeated")
    failed.disconnected?()
    failed.level?(1)
    clock.advance(1)
    bt.level?(0.25)
    await settle({ session.signal == .receiving }, "audio not detected")
    precondition(rig.levels == 1 && rig.failures == [.denied], "late capture callback")
    clock.advance(1.9)
    precondition(session.route != nil, "stall detected too early")
    clock.advance(0.11)
    precondition(rig.failures.last == .stalled && bt.stops == 1, "stalled stream stuck")
    let local = Attachment(1, "A")
    rig.devices = [local]
    session.start(deviceUID: "", permission: { true }, observe: rig.receive)
    await settle({ session.route?.device == 1 }, "did not recover with built-in microphone")
    precondition(session.signal == .waiting, "route treated as audio")
    bt.disconnected?()
    local.disconnected?()
    local.disconnected?()
    await settle({ local.stops == 1 }, "disconnect not handled")
    let missing = (0..<3).map { _ in Attachment(1, "A") }
    rig.devices = missing
    session.start(deviceUID: "B", permission: { true }, observe: rig.receive)
    for driver in missing {
        await settle({ driver.stops == 1 }, "missing pin not rejected")
        clock.advance(0.5)
    }
    precondition(rig.failures == [.denied, .stalled, .disconnected, .unavailable])
    let old = Attachment(4, "B")
    let replacement = Attachment(5, "B")
    rig.devices = [old, replacement]
    session.start(deviceUID: "A", permission: { true }, observe: rig.receive)
    await settle({ old.stops == 1 }, "retry did not release device")
    session.cancel()
    session.start(deviceUID: "B", permission: { true }, observe: rig.receive)
    await settle({ session.route?.device == 5 }, "reconnected UID failed to resolve")
    clock.advance(0.6, includeCancelled: true)
    replacement.interrupted = true
    let result = session.stop()
    precondition(result?.interrupted == true && result?.pcm.samples == [0.25, -0.5])
    clock.advance(6, includeCancelled: true)
    precondition(rig.failures.count == 4 && rig.routes == [4, 1, 5])
    print(
        "PASS simulated route readback, permissions, Bluetooth transitions, silence, stalls and recovery"
    )
}

@MainActor
private func changingProfile() async {
    for outcome in 0...3 {
        let rig = InputRig()
        let clock = TestClock()
        let session = InputSession(factory: rig, scheduler: clock, diagnostics: Diagnostics())
        let hidden = (0..<3).map { _ in Attachment(1, "attached") }
        for driver in hidden { driver.publishingProfile = true }
        let live = Attachment(2, "attached")
        live.publishingProfile = outcome == 3
        rig.devices = hidden + [live]
        session.start(deviceUID: "attached", permission: { true }, observe: rig.receive)
        for index in 0..<3 {
            await settle({ hidden[index].stops == 1 }, "profile attempt not released")
            precondition(
                rig.changes.count == index + 1 && rig.routes.isEmpty && rig.failures.isEmpty,
                "headset profile rejected too early")
            if index < 2 {
                clock.advance(index == 0 ? 0.13 : 0.36)
                precondition(rig.changes[index].1.cancelled)
            }
        }
        clock.advance(0.5)
        let (appeared, observer) = rig.changes.last!
        if outcome == 1 { session.cancel() }
        if outcome < 2 {
            appeared()
            appeared()
            rig.changes[0].0()
        }
        if outcome == 0 {
            await settle({ rig.routes == [2] }, "late headset stream ignored")
        }
        clock.advance(1.1, includeCancelled: true)
        if outcome == 1 {
            precondition(live.opens == 0 && rig.failures.isEmpty, "resurrected cancelled profile")
        } else if outcome == 3 {
            await settle({ rig.failures == [.unavailable] }, "profile retry never expired")
        } else {
            await settle({ rig.routes == [2] }, "profile did not open")
            precondition(live.opens == 1 && session.signal == .waiting)
        }
        precondition(observer.cancelled)
        appeared()
        session.cancel()
        clock.advance(3, includeCancelled: true)
        precondition(session.route == nil && rig.failures.count == (outcome == 3 ? 1 : 0))
    }
}

@MainActor
private func queuedMeter() async {
    let rig = InputRig()
    let clock = TestClock()
    let session = InputSession(factory: rig, scheduler: clock, diagnostics: Diagnostics())
    let mic = Attachment(11, "active")
    rig.devices = [mic]
    session.start(deviceUID: "active", permission: { true }, observe: rig.receive)
    await settle({ session.route?.device == 11 }, "meter did not open")
    clock.advance(3.96)
    // The converter delivers while a main-actor update is still queued.
    // Run the stall timer before that update, then release the main actor.
    mic.level?(0.8)
    clock.advance(0.08)
    precondition(rig.failures.isEmpty && mic.stops == 0, "live stream reported stalled behind UI")
    clock.advance(0.80)
    await settle({ rig.levels == 1 }, "meter was not published")
    precondition(session.signal == .receiving)
    clock.advance(1.11)
    precondition(mic.stops == 0)
    clock.advance(0.02)
    precondition(rig.failures == [.stalled] && mic.stops == 1, "stale UI timestamp extended pickup")
    let again = Attachment(12, "silent")
    rig.devices = [again]
    session.start(deviceUID: "silent", permission: { true }, observe: rig.receive)
    await settle({ session.route?.device == 12 }, "recovery after meter deadline")
    for i in 0..<20000 {
        clock.advance(0.06)
        again.level?(0)
        if i % 48 == 0 {
            await withCheckedContinuation { c in Task { @MainActor in c.resume() } }
        }
    }
    await settle({ session.signal == .silent }, "silence not received")
    precondition(rig.failures == [.stalled] && again.stops == 0, "live silence reported as missing")
    precondition(rig.levels <= 48, "unbounded queued meter")
    session.progressRequired = true
    let silentCount = rig.levels
    for i in 1...10 {
        clock.advance(0.06)
        again.level?(0)
        await settle({ rig.levels == silentCount + i }, "lost held shortcut progress")
    }
    session.progressRequired = false
    again.level?(0.6)
    await settle({ session.signal == .receiving }, "first sound suppressed")
    clock.advance(0.51)
    again.level?(0)
    await settle({ session.signal == .silent }, "return to silence suppressed")
    session.cancel()
    precondition(again.stops == 1)
    print(
        "PASS independent frame arrival, queued UI, 20 minutes of virtual silence, stall and restart"
    )
}

@MainActor
private func restartFromSignal() async {
    let rig = InputRig()
    let first = Attachment(17, "A")
    let second = Attachment(18, "B")
    rig.devices = [first, second]
    let clock = TestClock()
    let session = InputSession(factory: rig, scheduler: clock, diagnostics: Diagnostics())
    session.start(deviceUID: "A", permission: { true }) { event in
        if case .signal(.receiving) = event {
            session.start(deviceUID: "B", permission: { true }, observe: rig.receive)
        }
    }
    await settle({ session.route?.device == 17 }, "first microphone missing")
    first.level?(0.7)
    await settle({ session.route?.device == 18 }, "reentrant start stuck")
    precondition(first.stops == 1 && rig.levels == 0, "previous meter reached a new observer")
    precondition(rig.signals == [.waiting], "second microphone presumed active")
    second.level?(0)
    await settle({ rig.levels == 1 }, "new meter not observed")
    session.cancel()
    precondition(second.stops == 1)
}
