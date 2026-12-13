import Foundation

/// A stalled player waits for a second player to have ACTUALLY changed state.
/// Both processes still have to pass the normal observation, item and
/// generation checks. No system player, output device or audio is involved.
private enum Point: Int, CaseIterable {
    case initial, track, address, confirmation, pause, observed, paused, owned, restore, final,
        play, resumed
    var onStop: Bool { rawValue >= Self.paused.rawValue }
}

private final class Pair: @unchecked Sendable {
    static let slow = "a|1|x"
    static let quick = "b|2|x"
    static let both = [slow, quick]
    private let lock = NSLock()
    private let reply = DispatchSemaphore(value: 0)
    let target: Point
    private(set) var fired = 0
    private(set) var late = 0
    private(set) var pauseCount = 0
    private(set) var playCount = 0
    private var paused = Set<String>()
    private var queries = [String: Int]()
    init(_ target: Point) { self.target = target }
    func hold(_ point: Point, _ player: String) {
        guard target == point, player == Self.slow else { return }
        fired += 1
        if reply.wait(timeout: .now() + .milliseconds(180)) != .success { late += 1 }
    }
    func state(_ id: String) -> String {
        let next: Point = lock.withLock {
            queries[id, default: 0] += 1
            return [.initial, .confirmation, .observed, .paused, .final, .resumed][queries[id]! - 1]
        }
        hold(next, id)
        let status = lock.withLock { paused.contains(id) ? "paused" : "playing" }
        if id == Self.quick && (target.onStop ? next == .resumed : next == .observed) {
            precondition(status == (target.onStop ? "playing" : "paused"))
            reply.signal()
        }
        return status
    }
    func change(_ id: String, _ operation: PlayerCommand) -> Bool {
        hold(operation == .pause ? .pause : .play, id)
        return lock.withLock {
            if operation == .pause {
                pauseCount += 1
                return paused.insert(id).inserted
            }
            playCount += 1
            return paused.remove(id) != nil
        }
    }
    func verify() {
        precondition(fired == 1 && paused.isEmpty && pauseCount == 2 && playCount == 2)
        precondition(queries == [Self.slow: 6, Self.quick: 6])
    }
}

private final class Port: PlayerControlling {
    let pair: Pair
    let tokens: [String]
    var inspected = Set<String>()
    init(_ pair: Pair, _ tokens: [String]) {
        self.pair = pair
        self.tokens = tokens
    }
    func runningPlayers() -> [String] { tokens }
    func authorized(_ id: String) -> Bool { true }
    func state(_ id: String) -> String? { pair.state(id) }
    func preparePause(_ id: String) { pair.hold(.track, id) }
    func ownershipValid(_ id: String) -> Bool {
        if inspected.insert(id).inserted { pair.hold(.owned, id) }
        return true
    }
    func command(_ operation: PlayerCommand, for id: String) -> () -> Bool {
        pair.hold(operation == .pause ? .address : .restore, id)
        return { [pair] in pair.change(id, operation) }
    }
}

@main enum Independent {
    static func main() throws {
        var missed = 0
        for point in Point.allCases {
            let devices = Pair(point)
            let gate = MediaGate()
            let controller = IndependentPlayers(running: { ["a", "b"] }) { bundle in
                let port = Port(devices, Pair.both.filter { $0.hasPrefix(bundle + "|") })
                return PlayerMediaController(players: port, gate: gate)
            }
            let session = MediaPauseSession(controller: controller)
            gate.setOperation(gate.start())
            try session.begin()
            try session.begin()
            gate.setOperation(gate.stop())
            session.end()
            session.end()
            devices.verify()
            missed += devices.late
            print(
                "LAB independent.players",
                [
                    point.rawValue, devices.fired, devices.late, devices.pauseCount,
                    devices.playCount,
                ])
        }
        print("LAB independent.blocked", [missed, Point.allCases.count])
        if missed != 0 { exit(42) }
        PendingChecks().test()
    }
}

/// Release both blocked permission checks from the same invalidation. Neither
/// OS reply can authorize work during or after a later session.
private final class PendingChecks: @unchecked Sendable {
    let gate = MediaGate()
    let entered = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)
    let done = DispatchSemaphore(value: 0)
    let resolved = DispatchSemaphore(value: 0)
    private let approved = Set(["a", "b"])
    func check(_ bundle: String) -> PlayerPermission {
        precondition(approved.contains(bundle))
        entered.signal()
        precondition(release.wait(timeout: .now() + 3) == .success)
        resolved.signal()
        return .allowed
    }
    func test() {
        let probe = PlayerPermissionProbe(players: Array(approved)) { self.check($0) }
        gate.setOperation(gate.start())
        DispatchQueue.global().async { [self] in
            let group = IndependentPlayers(running: { Array(self.approved) }) { bundle in
                PlayerMediaController(
                    players: WaitingPlayer(bundle: bundle, permissionProbe: probe), gate: self.gate)
            }
            precondition((try? group.pausePlaying()) == [])
            done.signal()
        }
        for _ in 0..<2 { precondition(entered.wait(timeout: .now() + 2) == .success) }
        gate.stop()
        precondition(done.wait(timeout: .now() + .milliseconds(300)) == .success)
        gate.setOperation(gate.start())
        for _ in 0..<2 { release.signal() }
        for _ in 0..<2 { precondition(resolved.wait(timeout: .now() + 2) == .success) }
        print("LAB independent.cancel", [2, 0])
    }
}

private struct WaitingPlayer: PlayerControlling {
    let bundle: String
    let permissionProbe: PlayerPermissionProbe?
    func runningPlayers() -> [String] { [bundle + "|42|x"] }
    func authorized(_ id: String) -> Bool { fatalError() }
    func state(_ player: String) -> String? { fatalError("retired state") }
    func ownershipValid(_ id: String) -> Bool { fatalError() }
    func command(_ action: PlayerCommand, for player: String) -> () -> Bool {
        fatalError("retired side effect")
    }
}
