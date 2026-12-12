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
