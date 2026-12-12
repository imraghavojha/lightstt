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

    func read(_ player: String) -> PlayerPermission {
        if player == "second" { return .allowed }
        let first = lock.withLock {
            reads += 1
            return reads == 1
        }
        if first {
            entered.signal()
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
    init(_ barrier: Barrier) {
        self.barrier = barrier
        permissionProbe = PlayerPermissionProbe(players: ["first", "second"]) {
            barrier.read($0)
        }
    }
    func runningPlayers() -> [String] { ["first|1|a", "second|2|b"] }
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

@main enum Preflight {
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
            if barrier.failed { missed += 1 }
        }
        print(
            "LAB preflight.overlap",
            [total, 6, missed, Int((DispatchTime.now().uptimeNanoseconds - start) / 1000)])
        if missed != 0 { exit(43) }
    }
}
