import Foundation

/// A resume is safe only after observing our pause and no subsequent player change.
final class MediaIntentTracker: @unchecked Sendable {
    private let lock = NSLock()
    private var awaitingPause = false
    private var valid = false
    func begin() { lock.lock(); awaitingPause = true; valid = true; lock.unlock() }
    func playbackChanged(_ playing: Bool?) {
        lock.lock(); defer { lock.unlock() }
        guard valid else { return }
        if awaitingPause && playing == false { awaitingPause = false }
        else { valid = false }
    }
    func playerChanged() { lock.lock(); valid = false; lock.unlock() }
    func finish(_ action: () -> Bool) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard valid && !awaitingPause else { valid = false; awaitingPause = false; return false }
        guard action() else { return false }
        valid = false; awaitingPause = false
        return true
    }
    func cancel() { lock.lock(); valid = false; awaitingPause = false; lock.unlock() }
    func isValid() -> Bool { lock.lock(); defer { lock.unlock() }; return valid }
}

/// Player notifications can include a queued playing update before our pause.
final class PlayerIntentTracker: @unchecked Sendable {
    private let lock = NSLock()
    private var ownership: [String: (awaitingPause: Bool, valid: Bool)] = [:]
    func begin(_ player: String) {
        lock.lock(); defer { lock.unlock() }
        // A relaunched application cannot inherit the old process's pause claim.
        if let bundle = player.split(separator: "|").first {
            let prefix = String(bundle) + "|"
            ownership = ownership.filter { !$0.key.hasPrefix(prefix) }
        }
        ownership[player] = (true, true)
    }
    func cancel(_ player: String) { lock.lock(); ownership.removeValue(forKey: player); lock.unlock() }
    func observedPause(_ player: String) {
        lock.lock(); defer { lock.unlock() }
        ownership[player]?.awaitingPause = false
    }
    func valid(_ player: String) -> Bool { lock.lock(); defer { lock.unlock() }; return ownership[player]?.valid == true && ownership[player]?.awaitingPause == false }
    func playbackChanged(bundle: String, state: String) {
        lock.lock(); defer { lock.unlock() }
        for player in ownership.keys where player.hasPrefix(bundle + "|") {
            guard var entry = ownership[player], entry.valid else { continue }
            if entry.awaitingPause {
                if state == "paused" { entry.awaitingPause = false }
                else if state != "playing" { entry.valid = false }
            } else if state != "paused" { entry.valid = false }
            ownership[player] = entry
        }
    }
}

protocol MediaControlling {
    func pausePlaying() throws -> [String]
    func resume(_ players: [String]) -> [String]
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
    }
}

struct NoopMediaController: MediaControlling {
    func pausePlaying() throws -> [String] { [] }
    func resume(_ players: [String]) -> [String] { [] }
}

/// Player operations are serialized by AudioSettings' session queue.
protocol PlayerControlling {
    func runningPlayers() -> [String]
    func authorized(_ player: String) -> Bool
    func state(_ player: String) -> String?
    func pause(_ player: String) -> Bool
    func resume(_ player: String) -> Bool
    func ownershipValid(_ player: String) -> Bool
    func observedPause(_ player: String)
}

extension PlayerControlling {
    func observedPause(_ player: String) {}
}

struct PlayerPauseError: Error { let paused: [String] }

final class PlayerMediaController: MediaControlling {
    var onObservedResume: (() -> Void)?
    var onUnconfirmedResume: (() -> Void)?
    private let waitForUpdate: (() -> Void)?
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
        for attempt in 0..<3 {
            if attempt > 0 {
                guard let waitForUpdate else { return false }
                waitForUpdate()
            }
            guard players.runningPlayers().contains(player), let state = players.state(player) else { return false }
            if state == desired { return true }
            if state == "stopped" { return false }
        }
        return false
    }
    func pausePlaying() throws -> [String] {
        let running = players.runningPlayers()
        var paused: [String] = []
        var failed = false
        for player in running {
            guard players.authorized(player), let state = players.state(player) else { failed = true; continue }
            if state == "playing" {
                if gate.ifActive({ players.pause(player) }),
                   observe("paused", for: player) {
                    players.observedPause(player)
                    paused.append(player)
                } else { failed = true }
                // Retain ownership even if the recording ended while pause was in flight.
                if !gate.operationIsActive() { break }
            }
        }
        if failed { throw PlayerPauseError(paused: paused) }
        return paused
    }
    func resume(_ paused: [String]) -> [String] {
        var pending: [String] = []
        for player in paused {
            guard players.runningPlayers().contains(player) else { continue }
            guard players.authorized(player), let state = players.state(player) else { continue }
            guard state == "paused", players.ownershipValid(player) else { continue }
            // The command may complete after another recording starts. Once sent,
            // ownership is discharged even if the generation changes during the reply.
            var sent = false
            _ = gate.ifStopped { sent = players.resume(player); return sent }
            if sent {
                if observe("playing", for: player) { onObservedResume?() }
                else { onUnconfirmedResume?() }
            } else if !gate.operationIsStopped() { pending.append(player) }
        }
        return pending
    }
}

protocol OutputVolumeControlling {
    func volumes() -> [(UInt32, Float)]
    func setVolume(_ value: Float, channel: UInt32)
}
final class OutputVolumeSession {
    private let controller: any OutputVolumeControlling
    private var previous: [(channel: UInt32, original: Float, applied: Float)] = []
    init(controller: any OutputVolumeControlling) { self.controller = controller }
    @discardableResult func begin(factor: Float) -> Bool {
        guard previous.isEmpty else { return true }
        let originals = controller.volumes()
        for (channel, value) in originals { controller.setVolume(value * factor, channel: channel) }
        let readback = Dictionary(uniqueKeysWithValues: controller.volumes())
        previous = originals.compactMap { channel, original in
            guard let applied = readback[channel], factor == 0 ? applied == 0 : abs(applied - original * factor) <= 0.05 && (original == 0 || applied < original) else { return nil }
            return (channel, original, applied)
        }
        return !originals.isEmpty && previous.count == originals.count
    }
    enum Restoration { case unchanged, restored, userAdjusted, unconfirmed }

    @discardableResult func end() -> Restoration {
        guard !previous.isEmpty else { return .unchanged }
        defer { previous = [] }
        let current = Dictionary(uniqueKeysWithValues: controller.volumes())
        let owned = previous.filter { current[$0.channel] == $0.applied }
        for entry in owned { controller.setVolume(entry.original, channel: entry.channel) }
        let observed = Dictionary(uniqueKeysWithValues: controller.volumes())
        guard previous.allSatisfy({ current[$0.channel] != nil }),
              owned.allSatisfy({ observed[$0.channel] == $0.original }) else { return .unconfirmed }
        return owned.count == previous.count ? .restored : .userAdjusted
    }
}

final class MediaGate: @unchecked Sendable {
    private let lock = NSLock()
    private var generation = 0
    private var active = false
    private var operation = 0
    func setOperation(_ token: Int) { lock.lock(); operation = token; lock.unlock() }
    func start() -> Int { lock.lock(); defer { lock.unlock() }; generation += 1; active = true; return generation }
    @discardableResult func stop() -> Int { lock.lock(); defer { lock.unlock() }; let token = active ? generation : generation - 1; if active { generation += 1; active = false }; return token }
    func isCurrent(_ token: Int) -> Bool { lock.lock(); defer { lock.unlock() }; return active && generation == token }
    func operationIsActive() -> Bool {
        lock.lock(); defer { lock.unlock() }
        return active && generation == operation
    }
    func ifActive(_ action: () -> Bool) -> Bool {
        operationIsActive() && action()
    }
    func operationIsStopped() -> Bool {
        lock.lock(); defer { lock.unlock() }
        return !active && generation == operation + 1
    }
    func ifStopped(_ action: () -> Bool) -> Bool {
        guard operationIsStopped() else { return false }
        let result = action()
        return operationIsStopped() && result
    }
}
