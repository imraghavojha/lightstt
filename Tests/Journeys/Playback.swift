import Foundation

/// These ports expose separate command and observed state. A delayed
/// pause changes only on the third poll. The "ignore" cases acknowledge
/// the command but never change state.
private final class Player: ImmediatePlayer {
    let action: PlayerAction
    let tracker = PlayerIntentTracker()
    var observed: String
    var running = true
    var pauseCalls = 0
    var resumeCalls = 0
    var updates = 0
    let key = "player|42"
    var pauses = 0
    var resumes = 0
    var uncertain = 0
    init(_ action: PlayerAction) {
        self.action = action
        observed = action == .alreadyPaused ? "paused" : "playing"
    }
    func runningPlayers() -> [String] { running ? [key, key] : [] }
    func authorized(_ player: String) -> Bool { action != .denied }
    func state(_ player: String) -> String? { observed }
    func preparePause(_ player: String) { tracker.begin(player) }
    func pause(_ player: String) -> Bool {
        precondition(tracker.claimPause(player), "pause without an active claim")
        pauseCalls += 1
        if ![.ignoresPause, .latePause].contains(action) { applyPause() }
        return true
    }
    func update() {
        updates += 1
        if action == .latePause && updates == 2 { applyPause() }
    }
    func applyPause() {
        observed = "paused"
        tracker.playbackChanged(bundle: "player", state: observed, item: 2)
    }
    func observedPause(_ player: String) { tracker.observedPause(player) }
    func resume(_ player: String) -> Bool {
        precondition(tracker.claimResume(player), "resume without an observed pause")
        resumeCalls += 1
        if action != .ignoresResume { observed = "playing" }
        return true
    }
    func ownershipValid(_ player: String) -> Bool { tracker.valid(player) }
    func change() {
        switch action {
        case .manualRestart:
            observed = "playing"
            tracker.playbackChanged(bundle: "player", state: "playing")
        case .interrupted:
            tracker.playbackChanged(bundle: "player", state: "playing")
            tracker.playbackChanged(bundle: "player", state: "paused")
        case .exited: running = false
        case .changedItem: tracker.playbackChanged(bundle: "player", state: "paused", item: 3)
        default: break
        }
    }
}
private final class Levels: OutputVolumeControlling {
    var volume: [UInt32: Float] = [1: 0.5, 2: 1]
    func volumes() -> [(UInt32, Float)] { volume.map { ($0.key, $0.value) } }
    func setVolume(_ value: Float, channel: UInt32) -> Bool {
        volume[channel] = value
        return true
    }
}

@MainActor
final class Playback {
    private let player: Player
    private let levels = Levels()
    private let gate: MediaGate
    private let session: MediaPauseSession
    private let volume: OutputVolumeSession
    private let take: Take
    init(_ take: Take, gate: MediaGate) {
        self.take = take
        self.gate = gate
        let player = Player(take.player)
        self.player = player
        let controller = PlayerMediaController(
            players: player, gate: gate, waitForUpdate: player.update)
        controller.onObservedPause = { player.pauses += 1 }
        controller.onObservedResume = { player.resumes += 1 }
        controller.onUnconfirmedResume = { player.uncertain += 1 }
        session = MediaPauseSession(controller: controller)
        volume = OutputVolumeSession(controller: levels)
    }

    func begin() {
        gate.setOperation(gate.start())
        var failed = false
        do {
            try session.begin()
            try session.begin()
        } catch { failed = true }
        let command = ![.denied, .alreadyPaused].contains(take.player)
        Check.require(
            failed == [.denied, .ignoresPause].contains(take.player), "pause failure hidden")
        Check.require(player.pauseCalls == (command ? 1 : 0), "extra pause")
        Check.require(player.pauses == (command && !failed ? 1 : 0), "unobserved pause")
        Check.require(
            volume.begin(factor: 0.5) && levels.volume == [1: 0.25, 2: 0.5], "attenuation")
        player.change()
        switch take.volumeAction {
        case 1: levels.volume[1] = 0.77
        case 2:
            levels.volume[1] = 0.85
            volume.observe(1, value: 0.85)
            levels.volume[1] = 0.25
            volume.observe(1, value: 0.25)
        case 3: levels.volume[2] = 0.125
        default: break
        }
    }

    func end() {
        let token = gate.stop()
        gate.setOperation(token)
        session.end()
        session.end()
        let restore = [.playing, .latePause, .ignoresResume].contains(take.player)
        Check.require(player.resumeCalls == (restore ? 1 : 0), "unintended or missing resume")
        Check.require(
            player.resumes == (restore && take.player != .ignoresResume ? 1 : 0),
            "resume unobserved")
        Check.require(
            player.uncertain == (take.player == .ignoresResume ? 1 : 0), "missed silent rejection")
        let state = volume.end()
        let final: [[UInt32: Float]] = [
            [1: 0.5, 2: 1], [1: 0.77, 2: 1], [1: 0.25, 2: 1], [1: 0.5, 2: 0.125],
        ]
        Check.require(levels.volume == final[take.volumeAction], "overwrote manual adjustment")
        Check.require(
            state == (take.volumeAction == 0 ? .restored : .userAdjusted), "restore outcome")
    }
}

/// Keep playback assertions behind the same media session guard as the app.
@MainActor
final class PlaybackPort: AudioDuckingDriver {
    weak var owner: Journey?
    init(_ owner: Journey) { self.owner = owner }
    func begin(options: DuckingOptions, completion: @escaping @Sendable (String?) -> Void) {
        guard let owner else { return }
        Check.require(owner.playback == nil, "duplicate playback owner")
        Check.require(
            owner.lifecycle.stage == .recording && owner.input.route?.device == owner.plan.id,
            "playback without live route")
        owner.playback = Playback(owner.plan, gate: owner.gate)
        owner.playback!.begin()
        completion(nil)
    }
    func end() {
        guard let owner else { return }
        Check.require(owner.playback != nil, "unowned playback restoration")
        owner.playback?.end()
        owner.playback = nil
    }
    func waitForRestoration() async {}
}
