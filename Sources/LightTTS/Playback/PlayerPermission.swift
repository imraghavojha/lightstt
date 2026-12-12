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
}
