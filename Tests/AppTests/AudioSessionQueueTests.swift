import Foundation
import LightTTSRuntime
import XCTest

@testable import LightTTS

/// The player runs only on AudioSettings' serial queue. The test inspects
/// responses after draining that queue. Only the two semaphores cross it.
private final class HeldPlayerReply: NowPlayingClient, @unchecked Sendable {
    enum Point: CaseIterable {
        case checkingPause, pause, pauseObserved, verifyingResume, changedTrack, play, lostPlay
    }

    let point: Point
    let entered = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)
    private var held = false
    private var playing = true
    private var item = "first"
    private var intent: MediaIntentTracker?
    private(set) var commands: [Bool] = []
    private(set) var outcomes: [RemotePlayback.Outcome] = []
    private(set) var expired = false

    init(_ point: Point) { self.point = point }

    private func intercept(_ stage: Point) {
        guard point == stage, !held else { return }
        held = true
        entered.signal()
        if release.wait(timeout: .now() + 5) != .success { expired = true }
    }

    func snapshot() -> PlayerSnapshot {
        let result = PlayerSnapshot.player(
            identity: ["app", "pid", "launch", item], playing: playing)
        if intent != nil && commands.isEmpty { intercept(.checkingPause) }
        if commands == [false] {
            if outcomes.contains(.paused) {
                intercept(.verifyingResume)
                intercept(.changedTrack)
                if point == .changedTrack { item = "next" }
            } else {
                intercept(.pauseObserved)
            }
        }
        return result
    }

    func send(play: Bool) -> Bool {
        commands.append(play)
        playing = play
        intercept(play ? .play : .pause)
        if point == .lostPlay, play, !held {
            intercept(.lostPlay)
            // A manual pause while the delivery of Play is uncertain.
            playing = false
            return false
        }
        return true
    }

    func subscribe(_ intent: MediaIntentTracker) -> Bool {
        self.intent = intent
        return true
    }
    func detach() { intent = nil }

    func controller(gate: MediaGate) -> RemotePlayback {
        RemotePlayback(client: self, gate: gate, update: {}) { self.outcomes.append($0) }
    }

    func verify(skipLast: Bool, file: StaticString = #filePath, line: UInt = #line) {
        let cycle = [false, true]
        let expected: [Bool]
        switch point {
        case .checkingPause: expected = skipLast ? [] : cycle
        case .pause, .pauseObserved, .verifyingResume, .lostPlay: expected = cycle
        case .changedTrack: expected = [false]
        case .play: expected = skipLast ? cycle : cycle + cycle
        }
        let context = "\(point), skipped final recording \(skipLast)"
        XCTAssertFalse(expired, context, file: file, line: line)
        XCTAssertNil(intent, context, file: file, line: line)
        XCTAssertEqual(commands, expected, context, file: file, line: line)
        XCTAssertEqual(
            playing, ![.lostPlay, .changedTrack].contains(point), context, file: file, line: line)
        XCTAssertEqual(
            outcomes.filter { $0 == .paused }.count, expected.filter { !$0 }.count, context,
            file: file, line: line)
        let plays = expected.filter { $0 }.count
        XCTAssertEqual(
            outcomes.filter { $0 == .requestedResume }.count, plays, context, file: file, line: line
        )
        XCTAssertEqual(
            outcomes.filter { $0 == .resumed }.count, point == .lostPlay ? 0 : plays, context,
            file: file, line: line)
        XCTAssertEqual(
            outcomes.filter { $0 == .unconfirmed }.count, point == .lostPlay ? 1 : 0, context,
            file: file, line: line)
    }
}

@MainActor
final class AudioSessionQueueTests: XCTestCase {
    func testQueuedRestartsDuringEveryPlayerRoundTrip() async {
        let options = DuckingOptions(mode: .pause, increaseMicrophoneVolume: false)
        for point in HeldPlayerReply.Point.allCases {
            for skipLast in [false, true] {
                let player = HeldPlayerReply(point)
                let settings = AudioSettings(media: player.controller)
                let service = AudioDuckingService(
                    driver: NativeAudioDuckingDriver(settings: settings))
                let first = SessionID(generation: 1)
                service.begin(session: first, options: options) { _ in }
                let holdingStop = [.verifyingResume, .changedTrack, .play, .lostPlay].contains(
                    point)
                if holdingStop {
                    await service.waitForRestoration()
                    service.end(session: first)
                }
                let held = await Task.detached {
                    player.entered.wait(timeout: .now() + 5) == .success
                }.value
                XCTAssertTrue(held, "did not reach \(point)")
                if !holdingStop { service.end(session: first) }
                for number in 2...32 {
                    let short = SessionID(generation: UInt64(number))
                    service.begin(session: short, options: options) { _ in
                        XCTFail("superseded reply")
                    }
                    service.end(session: short)
                }
                let last = SessionID(generation: 33)
                service.begin(session: last, options: options) { value in XCTAssertNil(value) }
                service.end(session: first)
                if skipLast { service.end(session: last) }
                player.release.signal()
                await service.waitForRestoration()
                service.end(session: last)
                await service.waitForRestoration()
                player.verify(skipLast: skipLast)
            }
        }
    }
}
