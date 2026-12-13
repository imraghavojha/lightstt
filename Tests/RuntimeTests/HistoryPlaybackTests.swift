import Foundation
import LightTTSRuntime
import XCTest

@MainActor
private final class PlaybackProbe: RecordingPlayer {
    var accepted = true
    var isPlaying = true
    var onFinish: ((Bool) -> Void)?
    var synchronousResult: Bool?
    var starts = [Double]()
    var stops = 0
    func play(from start: TimeInterval) -> Bool {
        starts.append(start)
        if let synchronousResult { onFinish?(synchronousResult) }
        return accepted
    }
    func stop() { stops += 1 }
}

@MainActor
final class HistoryPlaybackTests: XCTestCase {
    func testStaleCompletionAndDeadlineCannotStopNewSegmentOfSameItem() async {
        let clock = ManualScheduler()
        var changes = [HistoryPlayback.Change]()
        let playback = HistoryPlayback(scheduler: clock) { changes.append($0) }
        let id = UUID()
        let a = PlaybackProbe()
        let b = PlaybackProbe()
        let first = RecordingSegment(start: 0.5, end: 2)
        let second = RecordingSegment(start: 3.5, end: 6)
        playback.toggle(id: id, segment: first) { a }
        let late = a.onFinish
        playback.toggle(id: id, segment: second) { b }
        XCTAssertEqual(a.stops, 1)
        XCTAssertEqual(a.starts, [0.5])
        XCTAssertEqual(b.starts, [3.5])
        late?(true)
        late?(false)
        clock.advance(by: 2, includingCancelled: true)
        XCTAssertEqual(b.stops, 0)
        XCTAssertEqual(playback.playingID, id)
        XCTAssertEqual(playback.segment, second)
        clock.advance(by: 0.5)
        XCTAssertEqual(b.stops, 1)
        XCTAssertNil(playback.playingID)
        XCTAssertEqual(changes, [.playing(id, first), .stopped, .playing(id, second), .stopped])
    }

    func testToggleAndExplicitStopConsumeCallbacksOnlyOnce() async {
        var changes = [HistoryPlayback.Change]()
        let playback = HistoryPlayback(scheduler: ManualScheduler()) { changes.append($0) }
        let id = UUID()
        let probe = PlaybackProbe()
        playback.toggle(id: id, segment: nil) { probe }
        let late = probe.onFinish
        playback.toggle(id: id, segment: nil) {
            XCTFail("unexpected second play")
            return PlaybackProbe()
        }
        playback.stop()
        late?(false)
        XCTAssertEqual(probe.stops, 1)
        XCTAssertNil(playback.playingID)
        XCTAssertEqual(changes, [.playing(id, nil), .stopped])
    }

    func testRejectedSilentOrSynchronouslyFailedStartIsNeverPublishedAsPlaying() async {
        var changes = [HistoryPlayback.Change]()
        let playback = HistoryPlayback(scheduler: ManualScheduler()) { changes.append($0) }
        let id = UUID()
        for mode in 0..<3 {
            let probe = PlaybackProbe()
            probe.accepted = mode != 0
            probe.isPlaying = mode != 1
            if mode == 2 { probe.synchronousResult = false }
            playback.toggle(id: id, segment: nil) { probe }
            XCTAssertEqual(probe.stops, 1)
            XCTAssertNil(playback.playingID)
        }
        playback.toggle(id: id, segment: nil) { throw CocoaError(.fileReadUnknown) }
        for invalid in [Double.nan, Double.infinity, -1, 0, 1e300] {
            playback.toggle(id: id, segment: RecordingSegment(start: 0, end: invalid)) {
                XCTFail("invalid segment reached player")
                return PlaybackProbe()
            }
        }
        XCTAssertEqual(changes, Array(repeating: .failed, count: 9))
    }
}
