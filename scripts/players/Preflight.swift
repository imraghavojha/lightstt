import Foundation

/// The first player keeps its permission prompt service busy until another
/// application actually pauses. Keep all effects in memory, off the speakers.
private final class Barrier: @unchecked Sendable {
    private let lock = NSLock()
    private var reads = 0
    var count: Int { lock.withLock { reads } }
    let entered = DispatchSemaphore(value: 0)
    let playbackChanged = DispatchSemaphore(value: 0)
    let closed = DispatchSemaphore(value: 0)
    var expired = false
    let hold: Bool
    let paused = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)
    init(hold: Bool = false) { self.hold = hold }

    func read(_ player: String) -> PlayerPermission {
        if player == "second" { return .allowed }
        let first = lock.withLock {
            reads += 1
            return reads == 1
        }
        if first {
            entered.signal()
            if hold {
                precondition(release.wait(timeout: .now() + 3) == .success)
                closed.signal()
                // This approval belongs to the retired attempt.
                return .allowed
            }
            let missed = playbackChanged.wait(timeout: .now() + .milliseconds(600)) != .success
            lock.withLock { expired = missed }
            closed.signal()
        }
        return .denied
    }
    var failed: Bool { lock.withLock { expired } }
}

private final class TwoPlayers: PlayerControlling {
    let barrier: Barrier
    let permissionProbe: PlayerPermissionProbe?
    private(set) var pauses = 0
    private(set) var resumes = 0
    private(set) var playing = true
    private let single: Bool
    init(_ barrier: Barrier, single: Bool = false) {
        self.single = single
        self.barrier = barrier
        permissionProbe = PlayerPermissionProbe(players: ["first", "second"]) {
            barrier.read($0)
        }
    }
    func runningPlayers() -> [String] { single ? ["first|1|a"] : ["first|1|a", "second|2|b"] }
    func authorized(_ player: String) -> Bool {
        permissionProbe!.check(String(player.prefix(while: { $0 != "|" }))) == .allowed
    }
    func state(_ player: String) -> String? {
        precondition(player.hasPrefix("second|"))
        return playing ? "playing" : "paused"
    }
    func pause(_ player: String) -> Bool {
        precondition(player.hasPrefix("second|") && playing)
        pauses += 1
        playing = false
        barrier.playbackChanged.signal()
        barrier.paused.signal()
        return true
    }
    func resume(_ player: String) -> Bool {
        precondition(player.hasPrefix("second|") && !playing)
        resumes += 1
        playing = true
        return true
    }
    func ownershipValid(_ player: String) -> Bool { player.hasPrefix("second|") }
}

/// Issue fresh permission reads at Play time. The first player holds its
/// second permission reply until the independent player plays or a new take
/// begins. No player action or OS permission request leaves the test.
private final class RestoreChecks: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    let entered = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)
    let finished = DispatchSemaphore(value: 0)
    var firstRequests: Int { lock.withLock { count } }
    func reply(_ bundle: String) -> PlayerPermission {
        if bundle == "second" { return .allowed }
        let number = lock.withLock {
            count += 1
            return count
        }
        if number == 2 {
            entered.signal()
            precondition(release.wait(timeout: .now() + 2) == .success)
            finished.signal()
        }
        return .allowed
    }
}

private final class RestoringPlayers: PlayerControlling {
    let permissionProbe: PlayerPermissionProbe?
    private let users: [String]
    private(set) var paused = Set<String>()
    private(set) var played = [String]()
    var changed = false
    let ready = DispatchSemaphore(value: 0)
    init(_ check: RestoreChecks, single: Bool) {
        users = single ? ["first|1|a"] : ["first|1|a", "second|2|b"]
        permissionProbe = PlayerPermissionProbe(players: ["first", "second"]) { check.reply($0) }
    }
    func runningPlayers() -> [String] { users }
    func authorized(_ player: String) -> Bool {
        permissionProbe!.check(String(player.prefix(while: { $0 != "|" }))) == .allowed
    }
    func state(_ player: String) -> String? { paused.contains(player) ? "paused" : "playing" }
    func pause(_ player: String) -> Bool { paused.insert(player).inserted }
    func ownershipValid(_ player: String) -> Bool { !changed || !player.hasPrefix("first|") }
    func resume(_ player: String) -> Bool {
        precondition(ownershipValid(player) && paused.remove(player) != nil)
        played.append(player)
        if player.hasPrefix("second|") { ready.signal() }
        return true
    }
}

@main enum Preflight {
    static func restore(restarting: Bool, changed: Bool) -> Bool {
        let check = RestoreChecks()
        let players = RestoringPlayers(check, single: restarting)
        let gate = MediaGate()
        let direct = PlayerMediaController(players: players, gate: gate)
        let session = MediaPauseSession(controller: direct)
        gate.setOperation(gate.start())
        try! session.begin()
        precondition(players.paused == Set(players.runningPlayers()))
        gate.setOperation(gate.stop())
        players.changed = changed
        let done = DispatchSemaphore(value: 0)
        DispatchQueue(label: "test.restore").async {
            session.end()
            done.signal()
        }
        precondition(check.entered.wait(timeout: .now() + 1) == .success)
        let start = DispatchTime.now().uptimeNanoseconds
        let next = restarting ? gate.start() : 0
        let completion = restarting ? done : players.ready
        let timely = completion.wait(timeout: .now() + .milliseconds(300)) == .success
        let duration = Int((DispatchTime.now().uptimeNanoseconds - start) / 1000)
        check.release.signal()
        precondition(check.finished.wait(timeout: .now() + 2) == .success)
        if !restarting || !timely { precondition(done.wait(timeout: .now() + 2) == .success) }
        if restarting {
            // No Play from the interrupted Stop. The next recording must
            // recheck authorization and leave a replacement track alone.
            precondition(players.played.isEmpty)
            gate.setOperation(next)
            try! session.begin()
            gate.setOperation(gate.stop())
            session.end()
            session.end()
            precondition(check.firstRequests == (changed ? 3 : 4))
        }
        let expected = (restarting ? [] : ["second|2|b"]) + (changed ? [] : ["first|1|a"])
        precondition(players.played.sorted() == expected.sorted())
        print(
            "LAB preflight.restore",
            [restarting ? 1 : 0, changed ? 1 : 0, timely ? 1 : 0, duration])
        return timely
    }

    static func cancel(_ single: Bool) -> Bool {
        let barrier = Barrier(hold: true)
        let players = TwoPlayers(barrier, single: single)
        let gate = MediaGate()
        let direct = PlayerMediaController(players: players, gate: gate)
        let session = MediaPauseSession(controller: direct)
        let done = DispatchSemaphore(value: 0)
        gate.setOperation(gate.start())
        DispatchQueue(label: "test.media").async {
            try? session.begin()
            session.end()
            done.signal()
        }
        precondition(barrier.entered.wait(timeout: .now() + 2) == .success)
        if !single { precondition(barrier.paused.wait(timeout: .now() + 2) == .success) }
        if !single { Thread.sleep(forTimeInterval: 0.03) }
        let start = DispatchTime.now().uptimeNanoseconds
        gate.stop()
        let onTime = done.wait(timeout: .now() + .milliseconds(300)) == .success
        let duration = Int((DispatchTime.now().uptimeNanoseconds - start) / 1000)
        barrier.release.signal()
        precondition(barrier.closed.wait(timeout: .now() + 2) == .success)
        if !onTime { precondition(done.wait(timeout: .now() + 2) == .success) }
        let expected = single ? 0 : 1
        precondition(players.pauses == expected && players.resumes == expected && players.playing)
        // A retry must get a new response from the formerly blocked player.
        gate.setOperation(gate.start())
        do {
            try session.begin()
            preconditionFailure("stale permission")
        } catch let error as PlayerPauseError { precondition(error.commanded == !single) } catch {
            preconditionFailure("unknown failure")
        }
        gate.setOperation(gate.stop())
        session.end()
        precondition(
            players.pauses == 2 * expected && players.resumes == 2 * expected && players.playing
                && barrier.count == 2)
        print("LAB preflight.cancel", [single ? 1 : 2, onTime ? 1 : 0, duration])
        return onTime
    }

    // A stalled request spans many generations. An expired wait must
    // neither authorize a pause nor initiate more requests for that app.
    static func restart() {
        let barrier = Barrier(hold: true)
        let players = TwoPlayers(barrier)
        let probe = players.permissionProbe!
        let gate = MediaGate()
        let response = DispatchSemaphore(value: 0)
        let first = DispatchQueue(label: "test.settings")
        first.async {
            let value = probe.check("first", until: .now() + 2)
            precondition(value == .allowed)
            response.signal()
        }
        precondition(barrier.entered.wait(timeout: .now() + 1) == .success)
        let count = 100
        for _ in 0..<count {
            gate.setOperation(gate.start())
            var replies = 0
            probe.visit(players.runningPlayers(), gate: gate) { player, answer in
                precondition(player.hasPrefix("second|") && answer == .allowed)
                replies += 1
                gate.stop()
            }
            precondition(replies == 1 && barrier.count == 1)
        }
        // The active request is already waiting when the stale reply
        // arrives. Only a new OS request can authorize it.
        gate.setOperation(gate.start())
        var answers = [String: PlayerPermission]()
        probe.visit(["first|1|a", "second|2|b", "first|3|c"], gate: gate) { player, answer in
            precondition(answers.updateValue(answer, forKey: player) == nil)
            if player == "second|2|b" { barrier.release.signal() }
        }
        precondition(
            answers == ["first|1|a": .denied, "first|3|c": .denied, "second|2|b": .allowed])
        precondition(response.wait(timeout: .now() + 1) == .success && barrier.count == 2)
        print("LAB preflight.blocked", [count, barrier.count, answers.count])
    }

    static func main() {
        var missed = 0
        var total = 0
        let start = DispatchTime.now().uptimeNanoseconds
        for _ in 0..<6 {
            let barrier = Barrier()
            let players = TwoPlayers(barrier)
            let gate = MediaGate()
            let direct = PlayerMediaController(players: players, gate: gate)
            let session = MediaPauseSession(controller: direct)
            var issues: [PlayerPermission] = []
            direct.onPermissionIssue = { issues.append($0) }
            for _ in 0..<10 {
                gate.setOperation(gate.start())
                do {
                    try session.begin()
                    preconditionFailure("denied player must yield an incomplete result")
                } catch let error as PlayerPauseError {
                    precondition(error.commanded && error.paused == ["second|2|b"])
                } catch { preconditionFailure("unexpected media status") }
                precondition(!players.playing)
                gate.setOperation(gate.stop())
                session.end()
                precondition(players.playing)
                total += 1
            }
            precondition(barrier.entered.wait(timeout: .now() + 1) == .success)
            precondition(barrier.closed.wait(timeout: .now() + 1) == .success)
            precondition(players.pauses == 10 && players.resumes == 10 && barrier.count == 10)
            precondition(issues.count == 10)
            if barrier.failed {
                missed += 1
            } else {
                precondition(issues.allSatisfy { $0 == .denied })
            }
        }
        print(
            "LAB preflight.overlap",
            [total, 6, missed, Int((DispatchTime.now().uptimeNanoseconds - start) / 1000)])
        if missed != 0 { exit(43) }
        let status = [cancel(true), cancel(false)]
        if status != [true, true] { exit(44) }
        restart()
        let attempts = [false, true].flatMap { start in
            [false, true].map { restore(restarting: start, changed: $0) }
        }
        if attempts.contains(false) { exit(45) }
    }
}
