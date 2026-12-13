import Foundation
import LightTTSRuntime
import XCTest

@MainActor
private final class RouterRecording: RecordingControlling {
    var snapshot = RecordingSnapshot(phase: .idle, sessionID: nil, startDate: nil, message: nil)
    var generation: UInt64 = 0
    var stops = 0
    var cancels = 0
    var onStart: (() -> Void)?
    var onStop: (() -> Void)?
    func snapshots() -> AsyncStream<RecordingSnapshot> { AsyncStream { $0.finish() } }
    @discardableResult func start(trigger: RecordingTrigger) -> SessionID? {
        generation += 1
        snapshot = RecordingSnapshot(
            phase: .recording, sessionID: SessionID(generation: generation), startDate: nil,
            message: nil)
        let id = snapshot.sessionID
        let notify = onStart
        onStart = nil
        notify?()
        return id
    }
    func stop() {
        stops += 1
        snapshot = RecordingSnapshot(phase: .idle, sessionID: nil, startDate: nil, message: nil)
        let notify = onStop
        onStop = nil
        notify?()
    }
    func cancel() {
        cancels += 1
        snapshot = RecordingSnapshot(phase: .idle, sessionID: nil, startDate: nil, message: nil)
    }
    func dismissResult() {}
    func beginShutdown() {}
    func finishShutdown() async {}
}

final class RecordingTriggerRouterTests: XCTestCase {
    @MainActor
    func testPushOwnershipAndMouseBoundary() async {
        let recording = RouterRecording()
        let scheduler = ManualScheduler()
        let router = RecordingTriggerRouter(recording: recording, scheduler: scheduler)
        router.handle(.toggle)
        router.handle(.pushDown)
        router.handle(.pushUp)
        XCTAssertEqual(recording.stops, 0)
        router.handle(.toggle)
        router.handle(.pushDown)
        router.handle(.pushUp)
        XCTAssertEqual(recording.stops, 2)
        router.handle(.mouseDown)
        scheduler.advance(by: 0.29)
        router.handle(.mouseUp)
        XCTAssertEqual(recording.stops, 2)
        router.handle(.toggle)
        router.handle(.mouseDown)
        scheduler.advance(by: 0.3)
        router.handle(.mouseUp)
        XCTAssertEqual(recording.stops, 4)
    }
}

extension RecordingTriggerRouterTests {
    @MainActor
    func testHoldCannotAdoptAReplacementDuringStart() async {
        for mouse in [false, true] {
            let recording = RouterRecording()
            let clock = ManualScheduler()
            let router = RecordingTriggerRouter(recording: recording, scheduler: clock)
            recording.onStart = {
                router.handle(.cancel)
                router.handle(.toggle)
            }
            router.handle(mouse ? .mouseDown : .pushDown)
            clock.advance(by: 0.4)
            router.handle(mouse ? .mouseUp : .pushUp)
            XCTAssertEqual(recording.generation, 2)
            XCTAssertEqual(recording.stops, 0)
            XCTAssertEqual(recording.snapshot.phase, .recording)
        }
    }
    @MainActor
    func testReleaseDuringStartFinishesThatHoldOnce() async {
        for mouse in [false, true] {
            let recording = RouterRecording()
            let clock = ManualScheduler()
            let router = RecordingTriggerRouter(recording: recording, scheduler: clock)
            recording.onStart = {
                clock.advance(by: 0.4)
                router.handle(mouse ? .mouseUp : .pushUp)
            }
            router.handle(mouse ? .mouseDown : .pushDown)
            XCTAssertEqual(recording.stops, 1)
            clock.advance(by: 0.5)
            router.handle(mouse ? .mouseUp : .pushUp)
            XCTAssertEqual(recording.stops, 1)
        }
    }
    @MainActor
    func testStopCallbackCanStartAnotherHold() async {
        for mouse in [false, true] {
            let recording = RouterRecording()
            let clock = ManualScheduler()
            let router = RecordingTriggerRouter(recording: recording, scheduler: clock)
            recording.onStop = { router.handle(mouse ? .mouseDown : .pushDown) }
            router.handle(mouse ? .mouseDown : .pushDown)
            clock.advance(by: 0.4)
            router.handle(mouse ? .mouseUp : .pushUp)
            XCTAssertEqual(recording.generation, 2)
            XCTAssertEqual(recording.stops, 1)
            clock.advance(by: 0.4)
            router.handle(mouse ? .mouseUp : .pushUp)
            XCTAssertEqual(recording.stops, 2)
        }
    }
    @MainActor
    func testOpeningTimeBelongsToMouseHold() async {
        let recording = RouterRecording()
        let clock = ManualScheduler()
        let router = RecordingTriggerRouter(recording: recording, scheduler: clock)
        recording.onStart = { clock.advance(by: 0.33) }
        router.handle(.mouseDown)
        router.handle(.mouseUp)
        XCTAssertEqual(recording.stops, 1)
    }
}
