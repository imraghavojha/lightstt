import Foundation
import XCTest

@testable import LightTTSRuntime

final class PasteObservationTests: XCTestCase {
    private final class Recorder: @unchecked Sendable {
        let finished = DispatchSemaphore(value: 0)
        let lock = NSLock()
        var calls = 0
        var results = [Bool]()
        func record(_ ok: Bool) {
            lock.withLock { results.append(ok) }
            finished.signal()
        }
        func next() -> Int {
            lock.withLock {
                calls += 1
                return calls
            }
        }
    }
    func testReadRetryOnlyForPendingAndOnlyOnce() {
        for initial in [PasteObservation.Result.pending, .rejected, .observed] {
            let recorder = Recorder()
            let check = PasteObservation { recorder.record($0) }
            check.observe { _ in recorder.next() == 1 ? initial : .observed }
            XCTAssertEqual(recorder.finished.wait(timeout: .now() + 3), .success)
            XCTAssertEqual(recorder.calls, initial == .pending ? 2 : 1)
            XCTAssertEqual(recorder.results, [initial != .rejected])
            XCTAssertFalse(check.current)
        }
    }
    func testLatePositiveCannotReplaceUnconfirmed() {
        let recorder = Recorder()
        let blocked = DispatchSemaphore(value: 0)
        let returned = DispatchSemaphore(value: 0)
        let check = PasteObservation(duration: .milliseconds(240)) { recorder.record($0) }
        check.observe { _ in
            _ = recorder.next()
            _ = blocked.wait(timeout: .now() + 3)
            returned.signal()
            return .observed
        }
        XCTAssertEqual(recorder.finished.wait(timeout: .now() + 2), .success)
        XCTAssertFalse(check.current)
        blocked.signal()
        XCTAssertEqual(returned.wait(timeout: .now() + 2), .success)
        XCTAssertEqual(recorder.finished.wait(timeout: .now() + 0.1), .timedOut)
        XCTAssertEqual(recorder.results, [false])
    }
}

extension PasteObservationTests {
    @MainActor
    func testReturnRequiresMatchingEvidenceForThisSubmission() async {
        let first = SubmissionReceipt()
        first.submit()
        let unobserved = await first.observedPaste()
        XCTAssertFalse(unobserved)
        for desired in [false, true] {
            let observation = PasteObservation { _ in }
            let ticket = SubmissionReceipt()
            ticket.submit(observing: observation)
            let wrong = PasteObservation { _ in }
            ticket.submit(observing: wrong)
            wrong.observe { _ in desired ? .rejected : .observed }
            observation.observe { _ in desired ? .observed : .rejected }
            let observed = await ticket.observedPaste()
            XCTAssertEqual(observed, desired)
            let again = await ticket.observedPaste()
            XCTAssertEqual(again, desired)
        }
    }
    @MainActor
    func testUnresponsiveTargetCannotBlockShiftToSend() async {
        let ticket = SubmissionReceipt()
        let observation = PasteObservation(duration: .milliseconds(65)) { _ in }
        ticket.submit(observing: observation)
        let began = DispatchTime.now().uptimeNanoseconds
        let observed = await ticket.observedPaste()
        XCTAssertFalse(observed)
        XCTAssertLessThan(DispatchTime.now().uptimeNanoseconds - began, 1_000_000_000)
    }
}
