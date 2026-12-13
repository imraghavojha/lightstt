import Foundation
import LightTTSRuntime

/// Only the serialized audio queue touches this adapter. Keep native observers for
/// the duration of the pause claim, including a rapid hand-off between recordings.
final class SystemMediaController: MediaControlling {
    private let gate: MediaGate
    private var direct: IndependentPlayers?
    private var remote: RemotePlayback?

    private let trace: PlaybackTrace
    init(gate: MediaGate, trace: PlaybackTrace) {
        self.gate = gate
        self.trace = trace
    }

    private func supportedPlayers() -> IndependentPlayers {
        if let direct { return direct }
        let group = IndependentPlayers(running: AutomationPlayers.runningBundles) {
            [gate, trace] bundle in
            let controller = PlayerMediaController(
                players: SystemPlayerController(trace: trace, only: bundle), gate: gate
            ) {
                Thread.sleep(forTimeInterval: 0.05)
            }
            controller.onPermissionIssue = trace.permission
            controller.onObservedPause = { [trace] in trace.record(.pauseObserved) }
            controller.onUnconfirmedResume = { [trace] in trace.record(.resumeUnconfirmed) }
            controller.onObservedResume = { [trace] in trace.record(.resumeObserved) }
            return controller
        }
        direct = group
        return group
    }

    private func systemPlayer() -> RemotePlayback {
        if let remote { return remote }
        let controller = RemotePlayback(
            client: SystemNowPlaying(), gate: gate, update: { Thread.sleep(forTimeInterval: 0.06) }
        ) { [log = trace] outcome in
            switch outcome {
            case .idle: log.record(.playbackIdle)
            case .paused: log.record(.pauseObserved)
            case .requestedResume: log.record(.resumeRequested)
            case .resumed: log.record(.resumeObserved)
            case .unconfirmed: log.record(.resumeUnconfirmed)
            case .relinquished: log.record(.playbackChanged)
            }
        }
        remote = controller
        return controller
    }

    func pausePlaying() throws -> [String] {
        var directFailed = false
        do {
            let owned = try supportedPlayers().pausePlaying()
            if !owned.isEmpty { return owned }
        } catch let error as PlayerPauseError {
            // Keep partial claims. A second pause must not target a replacement client.
            if !error.canTryOtherPlayer { throw error }
            directFailed = true
        }
        guard gate.operationIsActive() else { return [] }
        if !directFailed && OutputActivity.snapshot() == .idle {
            trace.record(.playbackIdle)
            return []
        }
        let result = try systemPlayer().pausePlaying()
        if directFailed && result.isEmpty { throw PlayerPauseError(paused: []) }
        return result
    }

    func resume(_ players: [String]) -> [String] {
        guard let first = players.first else { return [] }
        if first.contains("|") { return direct?.resume(players) ?? [] }
        return remote?.resume(players) ?? []
    }

    func releaseObservers() {
        direct = nil
        remote?.releaseObservers()
        remote = nil
    }
}
