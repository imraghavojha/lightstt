import Foundation

private struct RandomStream {
    var seed: UInt64
    mutating func next(_ bound: Int) -> Int {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return Int(seed >> 32) % bound
    }
}

@MainActor
private final class Simulation: RecordingActions, RuntimeScheduling, FocusCapturing,
    TranscriptClipboard
{
    var session = RecordingSession()
    var snapshot: RecordingSnapshot { session.snapshot }
    var monotonicTime: TimeInterval = 0
    var wallTime: Date { Date(timeIntervalSince1970: monotonicTime) }
    var writes: [String] = []
    var expected: [String] = []
    var cancelled: Set<Int> = []
    var cancelAtFocus = false
    var starts = 0
    var stops = 0
    var faults = 0
    lazy var router = RecordingTriggerRouter(recording: self, scheduler: self)
    func schedule(after delay: TimeInterval, _ action: @escaping @MainActor () -> Void)
        -> any ScheduledCancellation
    {
        fatalError("Unexpected scheduled work")
    }
    @discardableResult func start(trigger: RecordingTrigger) -> SessionID? {
        guard session.begin() != nil else { fatalError("overlapping start") }
        starts += 1
        return session.snapshot.sessionID
    }
    func stop() {
        precondition(session.advance(.processing, for: session.generation))
        stops += 1
    }
    func cancel() {
        cancelled.insert(session.generation)
        session.invalidate()
    }
    func fault() {
        faults += 1
        cancelled.insert(session.generation)
        session.invalidate(failed: true)
    }
    func captureAtStop() -> FocusTicket {
        FocusTicket {
            if self.cancelAtFocus { self.cancel() }
            return FocusResult(target: nil, disposition: .unavailable)
        }
    }
    func write(_ text: String, allowClipboardHistory: Bool) {
        writes.append(text)
    }
    func reply(_ token: Int, cancelDuring: Bool = false) async {
        let eligible = token == session.generation && session.stage == .processing
        let claim = session.claimDelivery(for: token)
        precondition(claim == eligible, "stale reply")
        guard claim else { return }
        precondition(!session.claimDelivery(for: token), "duplicate claim")
        let content = "complete-🙂-\(token)"
        cancelAtFocus = cancelDuring
        let delivery = InsertionService(
            focus: self, clipboard: self,
            options: {
                InsertionOptions(
                    simulateTyping: false, sendOnShift: false, restoreClipboard: true,
                    allowClipboardHistory: false)
            }, accessibilityGranted: { true }, shiftHeld: { false })
        let outcome = await delivery.deliver(content, to: delivery.captureAtStop(), autoPaste: true)
        {
            self.session.generation == token
        }
        if cancelDuring {
            precondition(outcome.delivery == .skipped)
        } else {
            precondition(!cancelled.contains(token) && outcome.delivery == .copied)
            expected.append(content)
            precondition(session.advance(.done, for: token))
        }
        precondition(writes == expected, "lost, duplicated, changed or post-cancel output")
    }
}

private final class Player: ImmediatePlayer {
    var playing = true
    var acknowledgeOnly = false
    var valid = true
    var onRead: (() -> Void)?
    var resumes = 0
    func runningPlayers() -> [String] { ["fixture"] }
    func state(_ player: String) -> String? {
        onRead?()
        return playing ? "playing" : "paused"
    }
    func authorized(_ player: String) -> Bool { true }
    func pause(_ player: String) -> Bool {
        if !acknowledgeOnly { playing = false }
        return true
    }
    func resume(_ player: String) -> Bool {
        resumes += 1
        playing = true
        return true
    }
    func ownershipValid(_ player: String) -> Bool { valid }
}

private func checkMedia(_ scenario: Int) throws {
    let player = Player()
    let gate = MediaGate()
    let session = MediaPauseSession(controller: PlayerMediaController(players: player, gate: gate))
    gate.setOperation(gate.start())
    player.acknowledgeOnly = scenario == 0
    do {
        try session.begin()
        precondition(!player.acknowledgeOnly && !player.playing, "unobserved pause")
    } catch is PlayerPauseError {
        precondition(player.acknowledgeOnly)
    }
    if scenario == 1 { player.valid = false }
    if scenario == 2 { player.playing = true }
    gate.stop()
    if scenario == 3 { _ = gate.start() }
    if scenario == 5 || scenario == 6 {
        var reads = 0
        player.onRead = { [unowned player] in
            reads += 1
            // Either one of the paused replies belongs to another item.
            player.valid = reads != scenario - 4
        }
    }
    session.end()
    session.end()
    if scenario == 6 {
        precondition(player.resumes == 0, "changed item while awaiting paused reply")
    }
    precondition(player.resumes == (scenario == 4 ? 1 : 0), "unintended or missing resume")
}

@main
struct Sequences {
    @MainActor static func main() async throws {
        if CommandLine.arguments.dropFirst().first == "--report" {
            do {
                var input = Data()
                while input.count <= 32_768,
                    let block = try FileHandle.standardInput.read(upToCount: 32_769 - input.count),
                    !block.isEmpty
                {
                    input.append(block)
                }
                let trace = try DiagnosticReplay(input)
                await trace.run()
            } catch {
                print(
                    "Rejected diagnostic report", (error as? DiagnosticReplay.Problem) ?? .malformed
                )
                exit(65)
            }
            return
        }
        checkTransitions()
        checkDeadlines()
        checkReadback()
        if CommandLine.arguments.dropFirst().first == "--trace" {
            let steps = CommandLine.arguments[2].split(separator: ",").map {
                Interaction(rawValue: UInt8($0)!)!
            }
            await Replay.verify(steps, seed: 0)
            print("PASS replay, events", steps.count)
            return
        }
        await Replay.verify([.pressMouse, .escape, .pressMouse], seed: 0)
        try await DiagnosticReplay.check()
        await checkInputScenarios()
        // Exercise every transport contract even when replaying one seed.
        // Check ownership and command readback before crossing IPC boundaries.
        for scenario in 0...6 { try checkMedia(scenario) }
        try checkMediaScenarios()
        checkPermissionScenarios()
        let board = Simulation()
        let service = InsertionService(
            focus: board, clipboard: board,
            options: {
                InsertionOptions(
                    simulateTyping: false, sendOnShift: false, restoreClipboard: false,
                    allowClipboardHistory: false)
            }, accessibilityGranted: { false }, shiftHeld: { false })
        for autoPaste in [false, true] {
            let receipt = SubmissionReceipt(mayPublish: { false })
            let ticket = FocusTicket(receipt: receipt) {
                FocusResult(target: nil, disposition: .unavailable)
            }
            let result = await service.deliver("example", to: ticket, autoPaste: autoPaste) { true }
            precondition(
                board.writes.isEmpty && result.delivery == .historyOnly && !receipt.submitted,
                "overwrote newer clipboard")
        }
        let repeated = FocusTicket {
            FocusResult(target: nil, disposition: .unavailable)
        }
        let first = await service.deliver("fixture", to: repeated, autoPaste: false) { true }
        let duplicate = await service.deliver("fixture", to: repeated, autoPaste: false) { true }
        precondition(
            first.delivery == .copied && duplicate.delivery == .skipped && board.writes.count == 1,
            "duplicate publication")
        let traces = 100_000
        let requested = CommandLine.arguments.dropFirst().first
        let single = requested.flatMap(Int.init)
        precondition(requested == nil || (1...traces).contains(single ?? 0))
        let range = (single ?? 1)...(single ?? traces)
        var unique = Set<[Int]>()
        var verified = Set<Data>()
        let actions =
            Interaction.allCases + [
                .toggle, .push, .pressMouse, .toggle, .ready, .ready, .release, .releaseMouse,
                .toggle, .toggle, .ready, .reply, .ready, .reply, .longWait, .escape,
            ]
        var totals = [0, 0, 0, 0]
        for seed in range {
            var rng = RandomStream(seed: UInt64(seed))
            let sim = Simulation()
            let push = seed.isMultiple(of: 2)
            sim.router.handle(push ? .pushDown : .mouseDown)
            let old = sim.session.generation
            sim.router.handle(.cancel)
            sim.router.handle(.toggle)
            let active = sim.session.generation
            precondition(!sim.session.advance(.recording, for: old), "stale permission")
            precondition(sim.session.advance(.recording, for: active))
            sim.monotonicTime += 1
            sim.router.handle(push ? .pushUp : .mouseUp)
            precondition(sim.session.stage == .recording, "release stopped another take")
            sim.router.handle(.toggle)
            await sim.reply(old)
            await sim.reply(active, cancelDuring: seed.isMultiple(of: 3))
            try checkMedia(seed % 5)
            try await exerciseBoundaries(seed: seed, scheduler: sim)
            let sequence = (0..<36).map { _ in rng.next(15) }
            precondition(unique.insert(sequence).inserted)
            for event in sequence {
                sim.monotonicTime += Double(rng.next(501)) / 1000
                let current = sim.session.generation
                switch event {
                case 0...5:
                    sim.router.handle(
                        [ShortcutEvent.toggle, .pushDown, .pushUp, .mouseDown, .mouseUp, .cancel][
                            event])
                case 6, 7:
                    if sim.session.stage == .starting {
                        sim.session.advance(.recording, for: current)
                    }
                case 8:
                    if sim.session.stage == .starting { sim.fault() }
                case 9:
                    if sim.session.stage == .recording { sim.fault() }
                case 10:
                    if sim.session.stage == .processing { sim.fault() }
                case 11: await sim.reply(current)
                case 12: await sim.reply(current, cancelDuring: true)
                case 13: await sim.reply(old)
                default: sim.router.handle(.toggle)
                }
            }
            sim.router.handle(.cancel)
            sim.router.handle(.toggle)
            let recovery = sim.session.generation
            precondition(sim.session.advance(.recording, for: recovery))
            sim.router.handle(.toggle)
            await sim.reply(recovery)
            precondition(sim.session.stage == .done && sim.expected == sim.writes)
            var oracle = RandomStream(seed: UInt64(seed) ^ 0x392e_de18_5a66_02bf)
            let steps = (0..<48).map { _ in actions[oracle.next(actions.count)] }
            precondition(verified.insert(Data(steps.map(\.rawValue))).inserted)
            await Replay.verify(steps + Replay.recover, seed: seed)
            totals[0] += sim.starts
            totals[1] += sim.stops
            totals[2] += sim.faults
            totals[3] += sim.writes.count
        }
        print(
            "PASS independent oracle traces", verified.count, "events",
            verified.count * (48 + Replay.recover.count))
        var input = InputHealth(now: 0)
        precondition(input.signal == .waiting && !input.stalled(now: 3))
        precondition(input.stalled(now: 4))
        input.receive(level: 0, now: 3)
        precondition(input.signal == .silent && !input.stalled(now: 4))
        input.receive(level: 0.001, now: 5)
        precondition(input.signal == .receiving && input.stalled(now: 8))
        precondition(!InputHealth.verified(expected: 5, actual: 6))
        precondition(!InputHealth.verified(expected: 0, actual: 0))
        let log = Diagnostics()
        for _ in 0..<256 { log.record(.start) }
        log.record(.cancel)
        let report = try JSONSerialization.jsonObject(with: log.export()) as! [String: Any]
        let events = report["events"] as! [[String: Any]]
        precondition(events.count == 128 && events.last?["event"] as? String == "cancel")
        precondition(events.allSatisfy { Set($0.keys) == ["ms", "event"] })
        print(
            "PASS simulated seeds \(range), unique=\(unique.count) starts/stops/faults/writes=\(totals)"
        )
    }
}
