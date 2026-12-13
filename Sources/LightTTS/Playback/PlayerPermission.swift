import Foundation

enum PlayerPermission: Equatable, Sendable {
    case allowed, denied, notRequested, unavailable
}

/// The OS preflight may block indefinitely. Limit each app to one in-flight
/// query. A new session must get a fresh decision, even if a previous session
/// is waiting for the same permission.
final class PlayerPermissionProbe: Sendable {
    private final class Replies: @unchecked Sendable {
        enum Event {
            case available(String)
            case decision(String, PlayerPermission)
        }

        let ready = DispatchSemaphore(value: 0)
        private let lock = NSLock()
        private var events: [Event] = []

        func publish(_ event: Event) {
            lock.withLock { events.append(event) }
            ready.signal()
        }

        func next(until deadline: DispatchTime) -> Event? {
            guard ready.wait(timeout: deadline) == .success else { return nil }
            // Retirement also wakes this waiter, without a permission reply.
            return lock.withLock { events.isEmpty ? nil : events.removeFirst() }
        }
    }

    private final class Lane: @unchecked Sendable {
        private let lock = NSLock()
        private var busy = false
        private var waiting: [ObjectIdentifier: Replies] = [:]

        func reserve(_ replies: Replies) -> Bool {
            lock.withLock {
                if busy {
                    waiting[ObjectIdentifier(replies)] = replies
                    return false
                }
                busy = true
                return true
            }
        }

        func cancel(_ replies: Replies) {
            lock.withLock { waiting[ObjectIdentifier(replies)] = nil }
        }

        func release(_ key: String) {
            let notify = lock.withLock {
                busy = false
                defer { waiting.removeAll() }
                return waiting.values
            }
            // Waiting clients may now make their own requests. Never send
            // them the completed request's permission.
            for replies in notify { replies.publish(.available(key)) }
        }
    }

    private let lanes: [String: Lane]
    private let preflight: @Sendable (String) -> PlayerPermission

    init(players: [String], preflight: @escaping @Sendable (String) -> PlayerPermission) {
        lanes = Dictionary(uniqueKeysWithValues: players.map { ($0, Lane()) })
        self.preflight = preflight
    }

    /// Settings and callers without a session use a single check.
    /// Called off the main thread, with no cached positive or negative answers.
    func check(_ player: String, until deadline: DispatchTime = .now() + 1) -> PlayerPermission {
        var result = PlayerPermission.unavailable
        visit([player], gate: nil, until: deadline) { _, decision in result = decision }
        return result
    }

    /// Deliver decisions in arrival order on the caller's queue. Only the
    /// noninteractive permission reads run concurrently. A late reply holds
    /// no reference to the session, transport, player, or a later request.
    func visit(
        _ players: [String], gate: MediaGate?, phase: MediaGate.Phase = .pause,
        until deadline: DispatchTime = .now() + 1,
        receive: (String, PlayerPermission) -> Void
    ) {
        let replies = Replies()
        if let gate, !gate.watch(phase, replies.ready) { return }
        var pending = Dictionary(grouping: players) { String($0.prefix(while: { $0 != "|" })) }
        defer {
            gate?.forget(replies.ready)
            for key in pending.keys { lanes[key]?.cancel(replies) }
        }

        func active() -> Bool { gate?.permits(phase) ?? true }
        func request(_ key: String) {
            guard let lane = lanes[key] else {
                replies.publish(.decision(key, .unavailable))
                return
            }
            guard active(), DispatchTime.now() < deadline, lane.reserve(replies) else { return }
            DispatchQueue.global(qos: gate == nil ? .utility : .userInitiated).async {
                [preflight] in
                defer { lane.release(key) }
                guard DispatchTime.now() < deadline else { return }
                let status = preflight(key)
                if DispatchTime.now() < deadline { replies.publish(.decision(key, status)) }
            }
        }
        for key in pending.keys { request(key) }
        while !pending.isEmpty, active(), let event = replies.next(until: deadline) {
            switch event {
            case .available(let key):
                request(key)
            case .decision(let key, let status):
                for player in pending.removeValue(forKey: key) ?? [] {
                    guard active() else { return }
                    receive(player, status)
                }
            }
        }
        for player in pending.values.joined() {
            guard active() else { return }
            receive(player, .unavailable)
        }
    }
}
