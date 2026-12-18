import Foundation

/// Notifications and the actual state query may arrive in either order. The
/// confirmation is idempotent and cannot resurrect a revoked claim.
final class MediaIntentTracker: @unchecked Sendable {
    private let lock = NSLock()
    private enum State { case idle, checking, waiting, paused, committing }
    private var state = State.idle
    private var generation: UInt64 = 0

    /// Subscribe before the last identity check. A callback can arrive
    /// before a stale snapshot is returned. Never rearm after such a change.
    @discardableResult
    func begin(ifCurrent verify: () -> Bool = { true }) -> Bool {
        let token = lock.withLock {
            generation &+= 1
            state = .checking
            return generation
        }
        let same = verify()
        return lock.withLock {
            guard generation == token, state == .checking else { return false }
            state = same ? .waiting : .idle
            return same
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

    /// True commits one attempt, even when the driver cannot confirm it.
    /// False defers the claim only if no command was issued.
    func finish(_ action: () -> Bool) -> Bool {
        let token: UInt64? = lock.withLock {
            guard state == .paused else { return nil }
            state = .committing
            return generation
        }
        guard let token else { return false }
        // The driver can call back synchronously during send. Never hold the lock
        // while waiting for it or allow a second resume in that callback.
        let attempted = action()
        lock.withLock {
            if generation == token && state == .committing { state = attempted ? .idle : .paused }
        }
        return attempted
    }

    func cancel() { lock.withLock { state = .idle } }
    func isValid() -> Bool { lock.withLock { state == .paused } }
}

enum PlayerSnapshot: Equatable {
    case unavailable, idle
    case player(identity: [String], playing: Bool)

    /// Bind a system-wide command to an item *and* a process. Spotify and
    /// Chrome provide no unique ID, and macOS gives them a new content item
    /// ID on every metadata update, including our own pause. Comparing it
    /// would lose the claim on each recording. Prefer the track description
    /// and use the content item ID only when there is nothing else. The
    /// values go into a randomized, in-memory comparison token and are never
    /// stored or logged. An unknown playing item follows the normal
    /// unconfirmed pause path (owned attenuation).
    static func readback(process: [String], playing: Bool, metadata: NSDictionary?) -> Self {
        guard !process.isEmpty else { return .unavailable }
        for keys in [
            ["UniqueIdentifier"], ["Title", "Artist", "Album"], ["ContentItemIdentifier"],
        ] {
            let values = keys.map { key -> String in
                let value = metadata?["kMRMediaRemoteNowPlayingInfo" + key]
                if let text = value as? String { return text == "0" ? "" : text }
                if let number = value as? NSNumber, number.uint64Value > 0 {
                    return number.stringValue
                }
                return ""
            }
            // An artist or album alone does not identify a track.
            guard let first = values.first, !first.isEmpty else { continue }
            var hash = Hasher()
            hash.combine(keys)
            for opaque in values { hash.combine(opaque) }
            return .player(identity: process + [String(hash.finalize())], playing: playing)
        }
        return playing ? .unavailable : .idle
    }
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
    // The audio queue can receive Stop(A) after another Start was requested.
    // Only one Now Playing item can own the current observer. A retained
    // resume request for A cannot consume or revoke B's later pause.
    private var owner: [String]?

    private func relinquish() {
        owner = nil
        intent.cancel()
    }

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
        if let owner, first != .player(identity: owner, playing: false) {
            relinquish()
            report(.relinquished)
        }
        switch first {
        case .idle, .player(_, false):
            report(.idle)
            return []
        case .unavailable: throw PlayerPauseError(paused: [])
        case .player(let identity, true):
            guard !identity.isEmpty, gate.operationIsActive(),
                intent.begin(ifCurrent: { client.subscribe(intent) && client.snapshot() == first })
            else { throw PlayerPauseError(paused: []) }
            guard gate.ifActive({ client.send(play: false) }), observed(identity, playing: false)
            else {
                relinquish()
                throw PlayerPauseError(paused: [])
            }
            intent.playbackChanged(false)
            owner = identity
            report(.paused)
            return identity
        }
    }

    func resume(_ players: [String]) -> [String] {
        guard owner == players else { return [] }
        guard gate.operationIsStopped() else { return players }
        // The process, item and play state arrive in separate asynchronous
        // replies. Require consecutive complete snapshots before issuing Play.
        let expected = PlayerSnapshot.player(identity: players, playing: false)
        guard intent.isValid(), client.snapshot() == expected,
            intent.isValid(), client.snapshot() == expected
        else {
            report(.relinquished)
            relinquish()
            return []
        }
        var sent = false
        let attempted = intent.finish {
            guard gate.operationIsStopped() else { return false }
            report(.requestedResume)
            sent = client.send(play: true)
            // Losing a reply during a restart cannot authorize a second Play.
            return true
        }
        guard attempted else {
            if !gate.operationIsStopped() && intent.isValid() { return players }
            report(.relinquished)
            relinquish()
            return []
        }
        report(sent && observed(players, playing: true) ? .resumed : .unconfirmed)
        relinquish()
        return []
    }

    func releaseObservers() {
        relinquish()
        client.detach()
    }
}
