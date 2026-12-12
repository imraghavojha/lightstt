import Foundation

enum PlayerPermission: Equatable, Sendable {
    case allowed, denied, notRequested, unavailable
}

/// Noninteractive Automation preflight can block inside the OS even after
/// our deadline. Permit one such call per player. The next session gets
/// its own fresh check, never an earlier session's delayed permission.
final class PlayerPermissionProbe: Sendable {
    private final class Result: @unchecked Sendable {
        private let completed = DispatchSemaphore(value: 0)
        private let lock = NSLock()
        private var value: PlayerPermission = .unavailable

        func finish(_ permission: PlayerPermission) {
            lock.withLock { value = permission }
            completed.signal()
        }

        func wait(until deadline: DispatchTime) -> PlayerPermission {
            guard completed.wait(timeout: deadline) == .success else { return .unavailable }
            return lock.withLock { value }
        }
    }
    /// Each batch has its own mailbox. A timed-out OS reply has no reference
    /// to the session, the transport, or a later batch.
    private final class Replies: @unchecked Sendable {
        private let ready = DispatchSemaphore(value: 0)
        private let lock = NSLock()
        private var values: [(String, Bool)] = []

        func publish(_ key: String, allowed: Bool) {
            lock.withLock { values.append((key, allowed)) }
            ready.signal()
        }

        func next(until deadline: DispatchTime) -> (String, Bool)? {
            guard ready.wait(timeout: deadline) == .success else { return nil }
            return lock.withLock { values.removeFirst() }
        }
    }

    private let lanes: [String: DispatchSemaphore]
    private let preflight: @Sendable (String) -> PlayerPermission

    init(players: [String], preflight: @escaping @Sendable (String) -> PlayerPermission) {
        lanes = Dictionary(uniqueKeysWithValues: players.map { ($0, DispatchSemaphore(value: 1)) })
        self.preflight = preflight
    }

    // Called off the main thread. Do not cache positive or negative answers.
    func check(_ player: String, until deadline: DispatchTime = .now() + 1) -> PlayerPermission {
        guard let permit = lanes[player], permit.wait(timeout: deadline) == .success else {
            return .unavailable
        }
        let reply = Result()
        DispatchQueue.global(qos: .utility).async { [preflight] in
            let status = preflight(player)
            permit.signal()
            reply.finish(status)
        }
        return reply.wait(until: deadline)
    }

    /// Start both noninteractive probes together. Deliver replies, state
    /// queries and commands on the caller's serial audio queue. A blocked
    /// authorization for one app must not delay pausing an authorized peer.
    func visit(
        _ players: [String], until deadline: DispatchTime = .now() + 1,
        active: () -> Bool, receive: (String, Bool) -> Void
    ) {
        var pending = Dictionary(grouping: players) {
            String($0.prefix(while: { $0 != "|" }))
        }
        let replies = Replies()
        for key in pending.keys {
            guard let lane = lanes[key] else {
                replies.publish(key, allowed: false)
                continue
            }
            DispatchQueue.global(qos: .userInitiated).async { [preflight] in
                // At most one OS request per supported player, including a
                // previous request that outlived its own session deadline.
                guard lane.wait(timeout: deadline) == .success else { return }
                defer { lane.signal() }
                guard DispatchTime.now() < deadline else { return }
                let allowed = preflight(key) == .allowed
                guard DispatchTime.now() < deadline else { return }
                replies.publish(key, allowed: allowed)
            }
        }
        while active(), !pending.isEmpty, let (key, allowed) = replies.next(until: deadline) {
            for id in pending.removeValue(forKey: key) ?? [] {
                guard active() else { return }
                receive(id, allowed)
            }
        }
        for id in pending.values.joined() {
            guard active() else { return }
            receive(id, false)
        }
    }
}
