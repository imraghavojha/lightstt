import Foundation

/// A player can report a manual Pause during the final state lookup or
/// a manual Play while we prepare to restore. Validate and consume the
/// matching claim under one lock. IPC always runs outside the lock.
final class PlayerIntentTracker: @unchecked Sendable {
    private enum Stage { case checking, awaitingPause, paused }
    private struct Claim {
        var stage = Stage.checking
        var item: Int?
    }
    private let lock = NSLock()
    private var ownership: [String: Claim] = [:]

    func begin(_ player: String) {
        lock.withLock {
            // A relaunched application cannot inherit the old process's claim.
            if let bundle = player.firstIndex(of: "|") {
                let prefix = player[...bundle]
                ownership = ownership.filter { !$0.key.hasPrefix(prefix) }
            }
            ownership[player] = Claim()
        }
    }

    func claimPause(_ player: String) -> Bool {
        lock.withLock {
            guard ownership[player]?.stage == .checking else { return false }
            ownership[player]?.stage = .awaitingPause
            return true
        }
    }

    func cancel(_ player: String) {
        lock.withLock { ownership[player] = nil }
    }

    func observedPause(_ player: String) {
        lock.withLock {
            if ownership[player]?.stage == .awaitingPause { ownership[player]?.stage = .paused }
        }
    }

    func valid(_ player: String) -> Bool {
        lock.withLock { ownership[player]?.stage == .paused }
    }

    func claimResume(_ player: String) -> Bool {
        lock.withLock {
            guard ownership[player]?.stage == .paused else { return false }
            ownership[player] = nil
            return true
        }
    }

    func playbackChanged(bundle: String, state: String, item: Int? = nil) {
        lock.withLock {
            let prefix = bundle + "|"
            for player in ownership.keys where player.hasPrefix(prefix) {
                guard var entry = ownership[player] else { continue }
                if let item {
                    if let prior = entry.item, prior != item {
                        ownership[player] = nil
                        continue
                    }
                    entry.item = item
                }
                switch (entry.stage, state) {
                case (.checking, "playing"), (.awaitingPause, "playing"), (.paused, "paused"):
                    break
                case (.awaitingPause, "paused"): entry.stage = .paused
                default:
                    ownership[player] = nil
                    continue
                }
                ownership[player] = entry
            }
        }
    }
}

protocol MediaControlling {
    func pausePlaying() throws -> [String]
    func resume(_ players: [String]) -> [String]
    func releaseObservers()
}

extension MediaControlling {
    func releaseObservers() {}
}

final class MediaPauseSession {
    private let controller: any MediaControlling
    private var paused: [[String]] = []
    private var active = false
    init(controller: any MediaControlling) { self.controller = controller }
    func begin() throws {
        guard !active else { return }
        do { merge(try controller.pausePlaying()); active = true }
        catch let error as PlayerPauseError { merge(error.paused); active = true; throw error }
    }
    private func merge(_ players: [String]) { if !players.isEmpty && !paused.contains(players) { paused.append(players) } }
    func end() {
        guard active || !paused.isEmpty else { return }
        active = false
        paused = paused.map { controller.resume($0) }.filter { !$0.isEmpty }
        if paused.isEmpty { controller.releaseObservers() }
    }
}

struct NoopMediaController: MediaControlling {
    func pausePlaying() throws -> [String] { [] }
    func resume(_ players: [String]) -> [String] { [] }
}

enum PlayerCommand { case pause, play }

/// Player operations are serialized by AudioSettings' session queue.
protocol PlayerControlling {
    var permissionProbe: PlayerPermissionProbe? { get }
    func runningPlayers() -> [String]
    func authorized(_ player: String) -> Bool
    func state(_ player: String) -> String?
    /// Build the addressed operation without changing ownership. Resolve
    /// the process *before* the final observation and generation check.
    func command(_ action: PlayerCommand, for player: String) -> () -> Bool
    func ownershipValid(_ player: String) -> Bool
    func preparePause(_ player: String)
    func observedPause(_ player: String)
}

extension PlayerControlling {
    var permissionProbe: PlayerPermissionProbe? { nil }

    func permissions(
        _ ids: [String], gate: MediaGate, phase: MediaGate.Phase,
        receive: (String, PlayerPermission) -> Void
    ) {
        guard !ids.isEmpty else { return }
        guard let permissionProbe else {
            for id in ids {
                guard gate.permits(phase) else { return }
                let allowed = authorized(id)
                guard gate.permits(phase) else { return }
                receive(id, allowed ? .allowed : .unavailable)
            }
            return
        }
        permissionProbe.visit(ids, gate: gate, phase: phase, receive: receive)
    }

    func preparePause(_ player: String) {}
    func observedPause(_ player: String) {}
}

struct PlayerPauseError: Error {
    let paused: [String]
    var commanded = false

    // The original command might still arrive. Never send a second pause
    // through a global service that may now address a different application.
    var canTryOtherPlayer: Bool { paused.isEmpty && !commanded }
}

final class PlayerMediaController: MediaControlling {
    var onPermissionIssue: ((PlayerPermission) -> Void)?
    var onObservedPause: (() -> Void)?
    var onObservedResume: (() -> Void)?
    var onUnconfirmedResume: (() -> Void)?
    private let waitForUpdate: (() -> Void)?
    // The outer session can defer an old Stop until after another Start.
    // Its process list is a work queue. Only an uninterrupted observed pause
    // can authorize one Play, even when the player sends no notifications.
    private var resumable = Set<String>()
    private let players: any PlayerControlling
    private let gate: MediaGate
    init(players: any PlayerControlling, gate: MediaGate, waitForUpdate: (() -> Void)? = nil) {
        self.players = players
        self.gate = gate
        self.waitForUpdate = waitForUpdate
    }

    // A command can return before a supported player's state changes.
    // Recheck the same process without ever repeating a playback command.
    private func observe(_ desired: String, for player: String) -> Bool {
        for attempt in 0..<4 {
            if attempt > 0 {
                guard let waitForUpdate else { return false }
                waitForUpdate()
            }
            guard players.runningPlayers().contains(player) else { return false }
            guard let state = players.state(player) else { continue }
            if state == desired { return true }
            if state == "stopped" { return false }
        }
        return false
    }
    func pausePlaying() throws -> [String] {
        let running = Set(players.runningPlayers()).sorted()
        resumable.formIntersection(running)
        var paused: [String] = []
        var failed = false
        var commanded = false
        players.permissions(running, gate: gate, phase: .pause) { player, decision in
            if decision != .allowed { onPermissionIssue?(decision) }
            guard decision == .allowed, let state = readState(player) else {
                resumable.remove(player)
                failed = true
                return
            }
            if resumable.contains(player) &&
                (state != "paused" || !players.ownershipValid(player)) {
                resumable.remove(player)
            }
            if state == "playing" {
                // Reading a player can block. Check the generation again before sending.
                guard gate.operationIsActive() else { return }
                players.preparePause(player)
                // Looking up the playing item is a separate, potentially slow
                // IPC. A user pause in that gap belongs to the user even when
                // the player sends no notification.
                guard gate.operationIsActive() else { return }
                let pause = players.command(.pause, for: player)
                guard gate.operationIsActive() else { return }
                guard let fresh = readState(player) else { failed = true; return }
                guard fresh == "playing" else { return }
                if gate.ifActive({ commanded = true; return pause() }),
                   observe("paused", for: player) {
                    // An in-flight pause still needs a matching Stop.
                    players.observedPause(player)
                    resumable.insert(player)
                    onObservedPause?()
                    paused.append(player)
                } else { failed = true }
            }
        }
        if failed { throw PlayerPauseError(paused: paused, commanded: commanded) }
        return paused
    }
    private func readState(_ player: String) -> String? {
        for attempt in 0..<2 {
            if attempt != 0 {
                guard let waitForUpdate else { break }
                waitForUpdate()
            }
            guard players.runningPlayers().contains(player) else { break }
            if let value = players.state(player) { return value }
        }
        return nil
    }

    func resume(_ paused: [String]) -> [String] {
        // A pending identifier remains eligible through an interrupted wait.
        // A denial, new item or sent Play retires it, even without a reply.
        let owned = resumable.intersection(paused).sorted()
        players.permissions(owned, gate: gate, phase: .resume) { player, decision in
            guard resumable.remove(player) != nil, players.runningPlayers().contains(player) else {
                return
            }
            if decision != .allowed { onPermissionIssue?(decision) }
            guard decision == .allowed, let state = readState(player) else {
                onUnconfirmedResume?()
                return
            }
            guard state == "paused", players.ownershipValid(player) else { return }
            // A state reply can still say "paused" after a track change.
            // Require two complete observations of state and item. Consent
            // to resume cannot survive a failed or inconsistent sample.
            let play = players.command(.play, for: player)
            guard gate.operationIsStopped() else { resumable.insert(player); return }
            guard let confirmed = readState(player) else {
                onUnconfirmedResume?()
                return
            }
            guard confirmed == "paused", players.ownershipValid(player) else { return }
            // The command may complete after another recording starts. Once sent,
            // ownership is discharged even if the generation changes during the reply.
            var reply: Bool?
            _ = gate.ifStopped { reply = play(); return reply == true }
            guard let reply else { resumable.insert(player); return }
            if reply && observe("playing", for: player) { onObservedResume?() }
            else { onUnconfirmedResume?() }
        }
        return owned.filter { resumable.contains($0) }
    }
}

final class MediaGate: @unchecked Sendable {
    private let lock = NSLock()
    private var generation = 0
    private var active = false
    private var operation = 0
    func setOperation(_ token: Int) { lock.lock(); operation = token; lock.unlock() }
    // Each active player may be waiting for a separate OS permission.
    // Retire all of them before releasing a new generation.
    private var preflights: [DispatchSemaphore] = []
    enum Phase { case pause, resume }

    private func matches(_ phase: Phase) -> Bool {
        switch phase {
        case .pause: active && generation == operation
        case .resume: !active && generation == operation + 1
        }
    }
    func permits(_ phase: Phase) -> Bool { lock.withLock { matches(phase) } }

    func watch(_ phase: Phase, _ signal: DispatchSemaphore) -> Bool {
        lock.withLock {
            guard matches(phase) else { return false }
            preflights.append(signal)
            return true
        }
    }
    func forget(_ signal: DispatchSemaphore) {
        lock.withLock { preflights.removeAll { $0 === signal } }
    }
    func start() -> Int {
        lock.withLock {
            generation += 1
            active = true
            for preflight in preflights { preflight.signal() }
            preflights.removeAll()
            return generation
        }
    }
    @discardableResult func stop() -> Int {
        lock.withLock {
            guard active else { return generation - 1 }
            let token = generation
            generation += 1
            active = false
            for preflight in preflights { preflight.signal() }
            preflights.removeAll()
            return token
        }
    }
    func isCurrent(_ token: Int) -> Bool { lock.lock(); defer { lock.unlock() }; return active && generation == token }
    func operationIsActive() -> Bool {
        permits(.pause)
    }
    func ifActive(_ action: () -> Bool) -> Bool {
        operationIsActive() && action()
    }
    func operationIsStopped() -> Bool {
        permits(.resume)
    }
    func ifStopped(_ action: () -> Bool) -> Bool {
        guard operationIsStopped() else { return false }
        let result = action()
        return operationIsStopped() && result
    }
}
