import Foundation

/// Notifications and the actual state query may arrive in either order. The
/// confirmation is idempotent and cannot resurrect a revoked claim.
final class MediaIntentTracker: @unchecked Sendable {
    private let lock = NSLock()
    private enum State { case idle, waiting, paused, committing }
    private var state = State.idle
    private var generation: UInt64 = 0

    func begin() {
        lock.withLock {
            generation &+= 1
            state = .waiting
        }
    }

    func playbackChanged(_ playing: Bool?) {
        lock.withLock {
            if playing == false && (state == .waiting || state == .paused) {
                state = .paused
            } else {
                state = .idle
            }
        }
    }

    func playerChanged() { cancel() }

    func finish(_ action: () -> Bool) -> Bool {
        let token: UInt64? = lock.withLock {
            guard state == .paused else { return nil }
            state = .committing
            return generation
        }
        guard let token else { return false }
        // The driver can call back synchronously during send. Never hold the lock
        // while waiting for it or allow a second resume in that callback.
        let sent = action()
        lock.withLock {
            if generation == token && state == .committing { state = sent ? .idle : .paused }
        }
        return sent
    }

    func cancel() { lock.withLock { state = .idle } }
    func isValid() -> Bool { lock.withLock { state == .paused } }
}

enum PlayerSnapshot: Equatable {
    case unavailable, idle
    case player(identity: [String], playing: Bool)
}

protocol NowPlayingClient: AnyObject {
    func snapshot() -> PlayerSnapshot
    func subscribe(_ ownership: MediaIntentTracker) -> Bool
    func send(play: Bool) -> Bool
    func detach()
}

/// Session-queue owner of the system Now Playing path. Never toggle blindly.
/// A supported player uses a separate process-addressed controller.
final class RemotePlayback: MediaControlling {
    enum Outcome { case idle, paused, requestedResume, resumed, unconfirmed, relinquished }
    private let client: any NowPlayingClient
    private let gate: MediaGate
    private let update: () -> Void
    private let report: (Outcome) -> Void
    private let intent = MediaIntentTracker()

    init(
        client: any NowPlayingClient, gate: MediaGate, update: @escaping () -> Void,
        report: @escaping (Outcome) -> Void
    ) {
        self.client = client
        self.gate = gate
        self.update = update
        self.report = report
    }

    private func observed(_ identity: [String], playing: Bool) -> Bool {
        for attempt in 0..<4 {
            if attempt != 0 { update() }
            switch client.snapshot() {
            case .player(let current, let state):
                guard current == identity else { return false }
                if state == playing { return true }
            case .idle: return false
            case .unavailable: continue
            }
        }
        return false
    }

    func pausePlaying() throws -> [String] {
        let first = client.snapshot()
        switch first {
        case .idle, .player(_, false):
            report(.idle)
            return []
        case .unavailable: throw PlayerPauseError(paused: [])
        case .player(let identity, true):
            guard !identity.isEmpty, gate.operationIsActive(), client.subscribe(intent),
                client.snapshot() == first
            else { throw PlayerPauseError(paused: []) }
            intent.begin()
            guard gate.ifActive({ client.send(play: false) }), observed(identity, playing: false)
            else {
                intent.cancel()
                throw PlayerPauseError(paused: [])
            }
            intent.playbackChanged(false)
            report(.paused)
            return identity
        }
    }

    func resume(_ players: [String]) -> [String] {
        guard !players.isEmpty else { return [] }
        guard gate.operationIsStopped() else { return players }
        guard intent.isValid(), client.snapshot() == .player(identity: players, playing: false)
        else {
            report(.relinquished)
            intent.cancel()
            return []
        }
        let sent = intent.finish {
            guard gate.operationIsStopped() else { return false }
            report(.requestedResume)
            return client.send(play: true)
        }
        if !sent && !gate.operationIsStopped() && intent.isValid() { return players }
        report(sent && observed(players, playing: true) ? .resumed : .unconfirmed)
        intent.cancel()
        return []
    }

    func releaseObservers() {
        intent.cancel()
        client.detach()
    }
}
