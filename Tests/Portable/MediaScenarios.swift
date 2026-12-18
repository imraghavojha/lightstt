import Foundation

private final class PlaybackFixture: NowPlayingClient {
    var identity = ["one", "1", "launch"]
    var item: Int? = 1
    /// Spotify and Chrome supply a description and a content ID that changes
    /// with each metadata update, but no unique ID.
    var title: String?
    var contentID = 0
    var playing = true
    var available = true
    var observer: MediaIntentTracker?
    var acceptsObserver = true
    var actualPause = true
    var actualPlay = true
    var synchronous = false
    var commands = [Bool]()
    var onProbe: (() -> Void)?

    var afterProbe: (() -> Void)?
    var onPlay: (() -> Bool)?

    func snapshot() -> PlayerSnapshot {
        defer { afterProbe?() }
        onProbe?()
        guard available else { return .unavailable }
        if let title {
            contentID += 1
            return .readback(
                process: identity, playing: playing,
                metadata: [
                    "kMRMediaRemoteNowPlayingInfoTitle": title,
                    "kMRMediaRemoteNowPlayingInfoContentItemIdentifier": "\(contentID)",
                ])
        }
        return .readback(
            process: identity, playing: playing,
            metadata: item.map { ["kMRMediaRemoteNowPlayingInfoUniqueIdentifier": $0] })
    }

    func subscribe(_ ownership: MediaIntentTracker) -> Bool {
        observer = acceptsObserver ? ownership : nil
        return acceptsObserver
    }

    func send(play: Bool) -> Bool {
        commands.append(play)
        if play, let onPlay { return onPlay() }
        if play ? actualPlay : actualPause {
            playing = play
            if synchronous { observer?.playbackChanged(play) }
        }
        return true
    }

    func detach() { observer = nil }
}

private final class MixerFixture: OutputVolumeControlling {
    var levels: [(UInt32, Float)] = [(1, 0.5), (2, 0.25)]
    var writes = 0
    var delayed = false
    var pending = [UInt32: Float]()

    func volumes() -> [(UInt32, Float)] { levels }

    func setVolume(_ value: Float, channel: UInt32) -> Bool {
        writes += 1
        pending[channel] = value
        if !delayed { apply() }
        return true
    }

    func apply() {
        for (i, pair) in levels.enumerated() {
            levels[i].1 = pending[pair.0] ?? pair.1
        }
        pending.removeAll()
    }
}

private final class ManualTransport: ImmediatePlayer {
    var playback = "playing"
    var commands = [String]()
    var onAddress: ((PlayerCommand) -> Void)?
    func command(_ action: PlayerCommand, for player: String) -> () -> Bool {
        onAddress?(action)
        return { [self] in action == .pause ? pause(player) : resume(player) }
    }
    var onItemLookup: (() -> Void)?
    var onVerification: (() -> Void)?
    var lostReply: (() -> Void)?
    func runningPlayers() -> [String] { ["direct"] }
    func authorized(_ player: String) -> Bool { true }
    func state(_ player: String) -> String? { playback }
    func preparePause(_ player: String) { onItemLookup?() }
    func ownershipValid(_ player: String) -> Bool {
        onVerification?()
        return true
    }
    func pause(_ player: String) -> Bool {
        commands.append("pause")
        playback = "paused"
        return true
    }
    func resume(_ player: String) -> Bool {
        commands.append("play")
        if let lostReply {
            lostReply()
            return false
        }
        playback = "playing"
        return true
    }
}

private func checkManualChanges() throws {
    for beforePause in [true, false] {
        for userChoice in beforePause ? ["paused", "stopped"] : ["stopped", "playing"] {
            let gate = MediaGate()
            let transport = ManualTransport()
            let session = MediaPauseSession(
                controller: PlayerMediaController(players: transport, gate: gate))
            let change = { [unowned transport] in transport.playback = userChoice }
            if beforePause {
                transport.onItemLookup = change
            } else {
                transport.onVerification = change
            }
            gate.setOperation(gate.start())
            try session.begin()
            gate.setOperation(gate.stop())
            session.end()
            precondition(
                transport.playback == userChoice
                    && transport.commands == (beforePause ? [] : ["pause"]),
                beforePause ? "claimed a manual pause" : "played after a manual change")
        }
    }
}

private func checkAddressLookup() throws {
    for command in [PlayerCommand.pause, .play] {
        let gate = MediaGate()
        let player = ManualTransport()
        let session = MediaPauseSession(
            controller: PlayerMediaController(players: player, gate: gate))
        var restarted: Int?
        var intercepted = 0
        player.onAddress = { action in
            guard action == command else { return }
            intercepted += 1
            if action == .pause { gate.stop() } else { restarted = gate.start() }
        }
        gate.setOperation(gate.start())
        try? session.begin()
        if command == .play { gate.setOperation(gate.stop()) }
        session.end()
        player.onAddress = nil
        precondition(intercepted == 1)
        if command == .pause {
            precondition(
                player.commands.isEmpty && player.playback == "playing",
                "paused after cancellation during player discovery")
        } else {
            precondition(
                player.commands == ["pause"] && player.playback == "paused",
                "played after restart during player discovery")
            gate.setOperation(restarted!)
            try session.begin()
            gate.setOperation(gate.stop())
            session.end()
            session.end()
            precondition(player.commands == ["pause", "play"] && player.playback == "playing")
        }
    }
}

func checkMediaScenarios() throws {
    try checkAddressLookup()
    try checkManualChanges()
    try checkRestartAfterManualPause()
    try checkLostReplyDuringRestart()
    for value: Any in ["", "0", NSNumber(value: 0), NSNull(), ["ignored"]] {
        let metadata: NSDictionary = [
            "kMRMediaRemoteNowPlayingInfoUniqueIdentifier": value, "title": "test",
        ]
        precondition(
            PlayerSnapshot.readback(process: ["one"], playing: true, metadata: metadata)
                == .unavailable,
            "invalid item allowed")
    }
    let a = PlayerSnapshot.readback(
        process: ["one"], playing: true,
        metadata: ["kMRMediaRemoteNowPlayingInfoContentItemIdentifier": "a"])
    let b = PlayerSnapshot.readback(
        process: ["one"], playing: true,
        metadata: ["kMRMediaRemoteNowPlayingInfoContentItemIdentifier": "b"])
    precondition(
        a != b && a != .unavailable && b != .unavailable, "remote item replacement ignored")
    // The last system query can return a stale snapshot while its
    // subscription already reports that the user has taken control.
    for switchPlayer in [true, false] {
        let gate = MediaGate()
        let player = PlaybackFixture()
        player.onProbe = {
            if player.observer != nil {
                if switchPlayer {
                    player.observer?.playerChanged()
                } else {
                    player.observer?.playbackChanged(false)
                }
                player.onProbe = nil
            }
        }
        let session = MediaPauseSession(
            controller: RemotePlayback(
                client: player, gate: gate, update: {}, report: { _ in }))
        gate.setOperation(gate.start())
        var failed = false
        do { try session.begin() } catch is PlayerPauseError { failed = true }
        gate.setOperation(gate.stop())
        session.end()
        precondition(failed && player.commands.isEmpty, "overrode a player change during lookup")
    }
    for scenario in 0...16 {
        let gate = MediaGate()
        let player = PlaybackFixture()
        var outcomes: [RemotePlayback.Outcome] = []
        var updates = 0
        let bridge = RemotePlayback(
            client: player, gate: gate,
            update: {
                updates += 1
                if scenario == 9 && updates == 2 { player.playing = false }
                if scenario == 11 { player.available = true }
            }, report: { outcomes.append($0) })
        let session = MediaPauseSession(controller: bridge)
        gate.setOperation(gate.start())
        switch scenario {
        case 1: player.synchronous = true
        case 2, 9: player.actualPause = false
        case 3: player.playing = false
        case 4: player.available = false
        case 5: player.actualPlay = false
        case 6: player.acceptsObserver = false
        case 14: player.item = nil
        case 16:
            player.onProbe = {
                if !player.commands.isEmpty { player.item = 2 }
            }
        case 11:
            player.onProbe = {
                if !player.commands.isEmpty {
                    player.onProbe = nil
                    player.available = false
                }
            }
        default: break
        }
        do {
            try session.begin()
            precondition(
                ![2, 4, 6, 14, 16].contains(scenario), "unconfirmed media action accepted")
        } catch is PlayerPauseError {
            precondition([2, 4, 6, 14, 16].contains(scenario), "unexpected playback failure")
        }
        switch scenario {
        case 7: player.identity[2] = "relaunched"
        case 8:
            player.observer?.playbackChanged(true)
            player.observer?.playbackChanged(false)
        case 10: player.observer?.playerChanged()
        case 12: player.observer?.playbackChanged(false)
        case 13: player.item = 2
        case 15: player.item = nil
        default: break
        }
        gate.stop()
        session.end()
        session.end()
        let shouldResume = [0, 1, 5, 9, 11, 12].contains(scenario)
        let observed = shouldResume && scenario != 5
        precondition(
            player.commands.filter { $0 }.count == (shouldResume ? 1 : 0),
            "unexpected remote resume count")
        precondition(outcomes.contains(.resumed) == observed, "resume reported without readback")
        precondition(!shouldResume || outcomes.contains(.paused), "resume without pause")
        precondition(player.observer == nil, "media observer retained after release")
    }

    let tracker = PlayerIntentTracker()
    let player = "player|1|launch"
    for state in ["paused", "stopped", "unknown"] {
        tracker.begin(player)
        tracker.observedPause(player)
        precondition(!tracker.valid(player), "pre-command pause claim")
        tracker.playbackChanged(bundle: "player", state: state)
        precondition(!tracker.claimPause(player), "overrode manual transport before Pause")
        tracker.observedPause(player)
        precondition(!tracker.claimResume(player), "unowned Play after premature notification")
    }
    tracker.begin(player)
    precondition(tracker.claimPause(player))
    precondition(!tracker.claimPause(player), "duplicate Pause claim")
    tracker.observedPause(player)
    precondition(tracker.claimResume(player))
    precondition(!tracker.claimResume(player), "duplicate Play claim")
    tracker.begin(player)
    precondition(tracker.claimPause(player))
    tracker.observedPause(player)
    precondition(tracker.valid(player))
    tracker.playbackChanged(bundle: "player", state: "playing")
    tracker.playbackChanged(bundle: "player", state: "paused")
    precondition(!tracker.claimResume(player), "overrode manual transport before Play")
    tracker.begin(player)
    precondition(tracker.claimPause(player))
    tracker.playbackChanged(bundle: "player", state: "paused", item: 1)
    tracker.playbackChanged(bundle: "player", state: "paused", item: 2)
    precondition(!tracker.valid(player), "track change ignored")

    for boost in [false, true] {
        let mixer = MixerFixture()
        mixer.delayed = true
        let volume = OutputVolumeSession(controller: mixer, waitForUpdate: { mixer.apply() })
        precondition(boost ? volume.boost() : volume.begin(factor: 0))
        let applied = mixer.levels[0].1
        mixer.levels[0].1 = 0.75
        volume.observe(1, value: mixer.levels[0].1)
        mixer.levels[0].1 = applied
        volume.observe(1, value: applied)
        precondition(volume.end() == .userAdjusted, "overwrote user volume")
        precondition(
            mixer.levels[0].1 == applied && mixer.levels[1].1 == 0.25, "overwrote user volume")
        precondition(mixer.writes == 3 && volume.end() == .unchanged)
    }
    let badMixer = MixerFixture()
    let invalid = OutputVolumeSession(controller: badMixer)
    for bad: [(UInt32, Float)] in [[(1, 0.1), (1, 0.5)], [(1, .nan)], [(1, .infinity)]] {
        badMixer.levels = bad
        precondition(!invalid.begin(factor: 0) && badMixer.writes == 0)
    }
    let partial = VolumeLayout.snapshot(read: { $0 == 1 ? 0.8 : nil }, channelCount: { 2 })
    precondition(partial.isEmpty, "accepted a partially writable device")
    let changedLayout = MixerFixture()
    changedLayout.delayed = true
    let layout = OutputVolumeSession(controller: changedLayout) {
        if changedLayout.levels.count == 2 { changedLayout.levels.append((3, 0.4)) }
        changedLayout.apply()
    }
    precondition(!layout.begin(factor: 0), "claimed mute on a new channel")
    precondition(layout.end() == .restored)
    precondition(changedLayout.levels.map { $0.1 } == [0.5, 0.25, 0.4])
    try checkRemoteVolatileItem()
    try checkRemoteHandoff()
    try checkRemoteLostReply()
    try checkRemoteStaleSnapshot()
    print("PASS simulated system players, callbacks, track replacement and volume ownership")
}

/// The content ID is different in every reply. The same track must resume
/// after each recording, and a track changed while paused must stay paused.
private func checkRemoteVolatileItem() throws {
    let gate = MediaGate()
    let player = PlaybackFixture()
    player.title = "first"
    let session = MediaPauseSession(
        controller: RemotePlayback(client: player, gate: gate, update: {}, report: { _ in }))
    for changed in [false, false, true] {
        player.commands = []
        gate.setOperation(gate.start())
        do { try session.begin() } catch {
            preconditionFailure("volatile item ID lost the pause claim")
        }
        if changed { player.title = "second" }
        gate.setOperation(gate.stop())
        session.end()
        precondition(
            player.commands == (changed ? [false] : [false, true]),
            changed ? "resumed a different track" : "volatile item ID lost the pause claim")
    }
}

private func checkRemoteHandoff() throws {
    // The app stopped A, then started B before the audio queue could
    // deliver end(). A and B must never consume each other's ownership.
    for which in 0..<5 {
        let player = PlaybackFixture()
        let gate = MediaGate()
        var resumed = 0
        let remote = RemotePlayback(client: player, gate: gate, update: {}) { event in
            if case .resumed = event { resumed += 1 }
        }
        let session = MediaPauseSession(controller: remote)
        gate.setOperation(gate.start())
        try session.begin()
        precondition(!player.playing && player.commands == [false])
        gate.stop()
        let next = gate.start()
        session.end()
        precondition(!player.playing && player.commands == [false])
        gate.setOperation(next)
        if which != 2 {
            player.item = 2
            player.playing = which != 4
            if which == 1 { player.identity[0] = "other" }
        }
        try session.begin()
        if which == 3 || which == 4 {
            // The original paused item reappears without another notification.
            player.item = 1
        }
        gate.stop()
        session.end()
        let play = which < 3
        let expected = which == 2 || which == 4 ? [false] : [false, false]
        precondition(
            player.commands == expected + (play ? [true] : []),
            "another player took the remote pause")
        precondition(resumed == (play ? 1 : 0) && player.playing == play)
        precondition(player.observer == nil)
    }
}

/// Stop was queued before the next Start. We saw the old player playing
/// again, and the user paused it before our second command. Notifications
/// can be missing. Its old pause claim must not authorize a later Play.
private func checkRestartAfterManualPause() throws {
    for transition in ["playing", "stopped"] {
        let gate = MediaGate()
        let player = ManualTransport()
        let session = MediaPauseSession(
            controller: PlayerMediaController(players: player, gate: gate))
        gate.setOperation(gate.start())
        try session.begin()
        precondition(player.commands == ["pause"] && player.playback == "paused")
        let stop = gate.stop()
        let next = gate.start()
        gate.setOperation(stop)
        session.end()
        player.playback = transition
        player.onItemLookup = { [unowned player] in player.playback = "paused" }
        gate.setOperation(next)
        try session.begin()
        player.playback = "paused"
        gate.setOperation(gate.stop())
        session.end()
        session.end()
        precondition(
            player.commands == ["pause"] && player.playback == "paused",
            "reused a superseded pause after rapid restart")
    }
}

private func checkLostReplyDuringRestart() throws {
    let gate = MediaGate()
    let player = ManualTransport()
    let controller = PlayerMediaController(players: player, gate: gate)
    let session = MediaPauseSession(controller: controller)
    var failures = 0
    controller.onUnconfirmedResume = { failures += 1 }
    gate.setOperation(gate.start())
    try session.begin()
    var next = 0
    player.lostReply = { next = gate.start() }
    gate.setOperation(gate.stop())
    session.end()
    player.lostReply = nil
    gate.setOperation(next)
    try session.begin()
    gate.setOperation(gate.stop())
    session.end()
    precondition(
        player.commands == ["pause", "play"] && failures == 1,
        "issued a second Play after a lost reply")
}

/// A command can be delivered even if the API returns false. A restart
/// in that gap cannot turn an unknown outcome into fresh consent.
func checkRemoteLostReply() throws {
    let gate = MediaGate()
    let player = PlaybackFixture()
    var outcomes = [RemotePlayback.Outcome]()
    let remote = RemotePlayback(client: player, gate: gate, update: {}) { outcomes.append($0) }
    let session = MediaPauseSession(controller: remote)
    gate.setOperation(gate.start())
    try session.begin()
    var next = 0
    player.onPlay = {
        // The command took effect and the user paused again, without
        // a notification. The second recording is already waiting.
        next = gate.start()
        return false
    }
    gate.setOperation(gate.stop())
    session.end()
    precondition(next > 0)
    player.onPlay = nil
    gate.setOperation(next)
    try session.begin()
    gate.setOperation(gate.stop())
    session.end()
    session.end()
    precondition(
        player.commands == [false, true] && !player.playing,
        "repeated a remote Play after a lost reply")
    precondition(
        outcomes == [.paused, .requestedResume, .unconfirmed, .idle] && player.observer == nil)
}

/// A state/item query is assembled from independent, asynchronous replies.
/// Make the first result stale with no notification from the player.
func checkRemoteStaleSnapshot() throws {
    for atStart in [true, false] {
        for scenario in 0...3 {
            let gate = MediaGate()
            let player = PlaybackFixture()
            var outcomes = [RemotePlayback.Outcome]()
            let remote = RemotePlayback(client: player, gate: gate, update: {}) {
                outcomes.append($0)
            }
            let session = MediaPauseSession(controller: remote)
            gate.setOperation(gate.start())
            if !atStart { try session.begin() }
            player.afterProbe = { [unowned player] in
                player.afterProbe = nil
                switch scenario {
                case 0: player.item = 2
                case 1: player.identity[2] = "new process"
                case 2: player.playing.toggle()
                default: player.available = false
                }
            }
            if atStart {
                var rejected = false
                do { try session.begin() } catch is PlayerPauseError { rejected = true }
                precondition(rejected && player.commands.isEmpty, "paused from a stale snapshot")
            }
            gate.setOperation(gate.stop())
            session.end()
            session.end()
            precondition(
                player.commands == (atStart ? [] : [false]), "played from a stale snapshot")
            precondition(!outcomes.contains(.resumed) && !outcomes.contains(.requestedResume))
            precondition(atStart || outcomes.last == .relinquished)
            precondition(player.observer == nil)
        }
    }
}
