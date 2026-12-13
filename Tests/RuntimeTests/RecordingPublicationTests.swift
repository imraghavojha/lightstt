import LightTTSRuntime
import XCTest

/// Publishing a stage can synchronously call back into the owner, even on MainActor.
/// The original caller must not then open the input, start music control, or drain a replacement.
@MainActor
private final class PublicationObserver {
    let clock = ManualScheduler()
    var next: ((RecordingPhase) -> Void)?
    var fired = [RecordingLifecycle.Deadline]()
    lazy var session = RecordingLifecycle(
        clock: clock,
        changed: { [weak self] phase in
            guard let self else { return }
            let fire = next
            next = nil
            fire?(phase)
        }, expired: { [weak self] in self?.fired.append($0) })

    func replace() {
        session.invalidate()
        XCTAssertNotNil(session.begin())
    }
}

final class RecordingPublicationTests: XCTestCase {
    @MainActor
    func testStartObserverCanCancelAndReplaceBeforePermissionRequest() async {
        let observer = PublicationObserver()
        let take = observer.session
        observer.next = { state in
            XCTAssertEqual(state, .starting)
            observer.replace()
        }
        XCTAssertNil(take.begin())
        XCTAssertEqual(take.stage, .starting)
        observer.clock.advance(by: 30, includingCancelled: true)
        XCTAssertEqual(observer.fired, [.opening])
    }

    @MainActor
    func testImmediateStopOnRouteVerificationCannotStartDucking() async {
        let observer = PublicationObserver()
        let take = observer.session
        let id = take.begin()!
        observer.next = { state in
            XCTAssertEqual(state, .recording)
            XCTAssertTrue(take.drain(id))
        }
        XCTAssertFalse(take.opened(id))
        XCTAssertEqual(take.deadline, .draining)
        XCTAssertTrue(take.transcribe(id))
    }

    @MainActor
    func testDrainCannotConsumeSuccessorAfterSynchronousCancel() async {
        for fault in [nil, InputSession.Failure.stalled, .disconnected] {
            let observer = PublicationObserver()
            let take = observer.session
            let id = take.begin()!
            XCTAssertTrue(take.opened(id))
            observer.next = { _ in observer.replace() }
            XCTAssertFalse(take.drain(id, fault: fault))
            XCTAssertEqual(take.deadline, .opening)
            XCTAssertFalse(take.transcribe(id))
            observer.clock.advance(by: 4, includingCancelled: true)
            XCTAssertTrue(observer.fired.isEmpty)
        }
    }

    @MainActor
    func testReplacementDuringLoadingOrConfirmationRetainsOnlyNewRequest() async {
        for stage in [RecordingSession.Stage.loading, .processing, .done] {
            let observer = PublicationObserver()
            let take = observer.session
            let id = take.begin()!
            XCTAssertTrue(take.opened(id) && take.drain(id) && take.transcribe(id))
            if stage == .processing { XCTAssertTrue(take.modelStage(.loading, for: id)) }
            observer.next = { _ in observer.replace() }
            if stage == .done {
                XCTAssertTrue(take.claimDelivery(for: id))
                XCTAssertFalse(take.delivered(id, copied: false))
            } else {
                XCTAssertFalse(take.modelStage(stage, for: id))
            }
            XCTAssertEqual(take.deadline, .opening)
            XCTAssertFalse(take.claimDelivery(for: id))
            observer.clock.advance(by: 360, includingCancelled: true)
            XCTAssertEqual(observer.fired, [.opening])
        }
    }
}
