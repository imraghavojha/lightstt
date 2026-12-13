import Foundation

/// Owns one playback. A driver is never reused between requests, even for the same file.
@MainActor
public protocol RecordingPlayer: AnyObject {
    var isPlaying: Bool { get }
    var onFinish: ((Bool) -> Void)? { get set }
    func play(from start: TimeInterval) -> Bool
    func stop()
}

@MainActor
public final class HistoryPlayback {
    public enum Change: Equatable {
        case stopped
        case playing(UUID, RecordingSegment?)
        case failed
    }

    public private(set) var playingID: UUID?
    public private(set) var segment: RecordingSegment?
    private let scheduler: any RuntimeScheduling
    private let change: (Change) -> Void
    private var deadline: (any ScheduledCancellation)?
    private var player: (any RecordingPlayer)?
    private var generation: UInt64 = 0

    public init(scheduler: any RuntimeScheduling, change: @escaping (Change) -> Void) {
        self.scheduler = scheduler
        self.change = change
    }

    public func toggle(
        id: UUID, segment next: RecordingSegment?, makePlayer: () throws -> any RecordingPlayer
    ) {
        let same = playingID == id && segment == next
        stop()
        guard !same else { return }

        if let next {
            guard next.start.isFinite, next.end.isFinite, next.start >= 0, next.end > next.start,
                next.end - next.start <= Double(Int.max) / 1_000_000_000
            else { return change(.failed) }
        }

        do {
            let driver = try makePlayer()
            generation &+= 1
            let current = generation
            player = driver
            driver.onFinish = { [weak self] success in
                self?.finish(current, success: success)
            }
            let accepted = driver.play(from: next?.start ?? 0)
            guard current == generation else { return }
            guard accepted, driver.isPlaying else { return finish(current, success: false) }
            playingID = id
            segment = next
            if let next {
                deadline = scheduler.schedule(after: next.end - next.start) { [weak self] in
                    self?.finish(current, success: true)
                }
            }
            change(.playing(id, next))
        } catch {
            change(.failed)
        }
    }

    public func stop() {
        finish(generation, success: true)
    }

    private func finish(_ current: UInt64, success: Bool) {
        guard current == generation, let player else { return }
        generation &+= 1
        deadline?.cancel()
        deadline = nil
        self.player = nil
        playingID = nil
        segment = nil
        player.onFinish = nil
        player.stop()
        change(success ? .stopped : .failed)
    }
}
