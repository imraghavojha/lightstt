import Foundation

private func ensure(_ valid: Bool, _ failure: @autoclosure () -> String = "invalid range") {
    if !valid {
        FileHandle.standardError.write(Data(("FAIL " + failure() + "\n").utf8))
        exit(2)
    }
}

/// Two independent silent transports. The oracle owns intended outcomes.
/// The adapter can only inspect player state and issue individual commands.
private final class Deck {
    enum Action: Int {
        case unchanged, play, stop, pauseDuringLookup, replacedDuringLookup
        case unavailable, denied, quit, ignorePause, rejectPause, replayAfterSwitch
        case observedChange, ignorePlay, rejectPlay, newPausedItem, slowPause
    }
    var state = "playing"
    var action = Action.unchanged
    var expected = "playing"
    var pauseCommands = 0
    var playCommands = 0
    var manual = false
    var staleReads = 0
    var changed = false
    var observed = false
    var pending = false
    var unconfirmed = false
    var failing = false

    /// Derive the expected commands and playback for this recording from
    /// the user's actions, independently of the command replies.
    func apply(_ action: Action) {
        self.action = action
        observed = false
        unconfirmed = false
        manual = false
        switch action {
        case .unchanged: break
        case .unavailable, .denied, .quit: pending = false
        case .stop: state = "stopped"
        case .observedChange, .newPausedItem:
            state = "paused"
            changed = true
            pending = false
        case .pauseDuringLookup, .replacedDuringLookup:
            state = "playing"
            manual = true
        default: state = "playing"
        }
        if state != "paused" { pending = false }
        expected = state
        failing = [.unavailable, .denied, .ignorePause, .rejectPause].contains(action)
        guard state == "playing", ![.unavailable, .denied, .quit].contains(action) else { return }
        if manual {
            expected = "paused"
        } else {
            pauseCommands += 1
            if !failing {
                expected = "paused"
                changed = false
                pending = true
                observed = true
            }
        }
    }

    func beforeStop() {
        if action == .replayAfterSwitch {
            state = "playing"
            expected = state
            pending = false
        }
        if action == .stop {
            // Later manual pause must not reactivate the old claim.
            state = "paused"
            expected = state
        }
    }

    func finalStop() -> Bool {
        guard pending else { return false }
        pending = false
        playCommands += 1
        if action == .ignorePlay || action == .rejectPlay {
            unconfirmed = true
            return false
        }
        expected = "playing"
        return true
    }
}

private final class Players: PlayerControlling {
    let decks = ["one": Deck(), "two": Deck()]
    private var pauses = [String: Int]()
    private var plays = [String: Int]()
    func runningPlayers() -> [String] {
        ["two", "one", "two"].filter { decks[$0]?.action != .quit }
    }
    func authorized(_ player: String) -> Bool { decks[player]!.action != .denied }
    func state(_ player: String) -> String? {
        let deck = decks[player]!
        if deck.staleReads > 0 {
            deck.staleReads -= 1
            return "playing"
        }
        return deck.action == .unavailable ? nil : deck.state
    }
    func preparePause(_ player: String) {
        let deck = decks[player]!
        if deck.action == .replacedDuringLookup { deck.changed = true }
        if deck.manual { deck.state = "paused" }
    }
    func ownershipValid(_ player: String) -> Bool { !decks[player]!.changed }
    func pause(_ player: String) -> Bool {
        let deck = decks[player]!
        pauses[player, default: 0] += 1
        if deck.action == .rejectPause { return false }
        if deck.action == .slowPause { deck.staleReads = 2 }
        if deck.action != .ignorePause { deck.state = "paused" }
        return true
    }
    func resume(_ player: String) -> Bool {
        let deck = decks[player]!
        plays[player, default: 0] += 1
        if deck.action == .rejectPlay { return false }
        if deck.action != .ignorePlay { deck.state = "playing" }
        return true
    }
    func check(_ seed: Int, _ step: Int) {
        for (key, deck) in decks {
            let right =
                deck.state == deck.expected && (plays[key] ?? 0) == deck.playCommands
                && (pauses[key] ?? 0) == deck.pauseCommands
            ensure(
                right,
                "player use disagreed with user intent at seed \(seed), step \(step), player \(key)"
            )
        }
    }
}

@main
enum Overlaps {
    static func main() {
        let arguments = CommandLine.arguments.dropFirst()
        let selection = arguments.first.flatMap(Int.init)
        ensure(arguments.isEmpty || (arguments.count == 1 && selection != nil))
        let seeds = (selection ?? 1)...(selection ?? 100_000)
        ensure(seeds.lowerBound > 0 && seeds.upperBound <= 100_000)
        var totalPauses = 0
        var totalResumes = 0
        var totalFailures = 0
        for seed in seeds {
            let gate = MediaGate()
            let player = Players()
            let adapter = PlayerMediaController(players: player, gate: gate, waitForUpdate: {})
            let session = MediaPauseSession(controller: adapter)
            var resumed = 0
            var missed = 0
            var paused = 0
            adapter.onObservedResume = { resumed += 1 }
            adapter.onUnconfirmedResume = { missed += 1 }
            adapter.onObservedPause = { paused += 1 }
            // An odd multiplier permutes the 40-bit space. The ten nibbles
            // encode a different ordered action sequence for every seed.
            let code = UInt64(seed) &* 0x9E37_79B9_7F4A_7C15
            gate.setOperation(gate.start())
            for step in 0..<5 {
                for (i, key) in ["one", "two"].enumerated() {
                    let nibble = Int((code >> (8 * step + 4 * i)) & 15)
                    player.decks[key]!.apply(Deck.Action(rawValue: nibble)!)
                }
                paused = 0
                var failed = false
                do { try session.begin() } catch { failed = true }
                let decks = player.decks.values
                ensure(failed == decks.contains { $0.failing }, "pause errors, seed \(seed)")
                ensure(
                    paused == decks.filter { $0.observed }.count, "pause evidence, seed \(seed)")
                if failed { totalFailures += 1 }
                totalPauses += paused
                player.check(seed, 2 * step)
                for deck in decks { deck.beforeStop() }
                let ended = gate.stop()
                let next = step == 4 ? nil : gate.start()
                gate.setOperation(ended)
                var recovered = 0
                if next == nil { for deck in decks where deck.finalStop() { recovered += 1 } }
                session.end()
                session.end()
                if let next { gate.setOperation(next) }
                player.check(seed, 2 * step + 1)
                ensure(resumed == recovered, "resume evidence, seed \(seed)")
                ensure(
                    missed == decks.filter { $0.unconfirmed }.count,
                    "silent resume failure, seed \(seed)")
                totalResumes += resumed
            }
        }
        print(
            "PASS simulated overlapping players", seeds,
            "observed pauses and resumes, pause failures", totalPauses, totalResumes, totalFailures)
    }
}
