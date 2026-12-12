import Foundation
import LightTTSRuntime

/// Only the serialized audio queue touches this adapter. Keep native observers for
/// the duration of the pause claim, including a rapid hand-off between recordings.
final class SystemMediaController: MediaControlling {
    private let gate: MediaGate
    private var direct: PlayerMediaController?
    private var remote: RemotePlayback?

    init(gate: MediaGate) { self.gate = gate }

    private func supportedPlayers() -> PlayerMediaController {
        if let direct { return direct }
        let controller = PlayerMediaController(players: SystemPlayerController(), gate: gate) {
            Thread.sleep(forTimeInterval: 0.05)
        }
        controller.onObservedPause = { Diagnostics.shared.record(.pauseObserved) }
        controller.onUnconfirmedResume = { Diagnostics.shared.record(.resumeUnconfirmed) }
        controller.onObservedResume = { Diagnostics.shared.record(.resumeObserved) }
        direct = controller
        return controller
    }

    private func systemPlayer() -> RemotePlayback {
        if let remote { return remote }
        let controller = RemotePlayback(
            client: SystemNowPlaying(), gate: gate, update: { Thread.sleep(forTimeInterval: 0.06) }
        ) { outcome in
            let log = Diagnostics.shared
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
            Diagnostics.shared.record(.playbackIdle)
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
