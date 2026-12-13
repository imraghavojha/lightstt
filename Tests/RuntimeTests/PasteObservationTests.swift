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

extension PasteObservationTests {
    @MainActor
    func testSlowReceiptCanProtectClipboardButCannotAuthorizeLateReturn() async {
        let observation = PasteObservation(duration: .seconds(3)) { _ in }
        let ticket = SubmissionReceipt()
        ticket.submit(observing: observation)
        let blocked = DispatchSemaphore(value: 0)
        observation.observe { _ in
            _ = blocked.wait(timeout: .now() + 4)
            return .observed
        }
        let evidence = Task { await ticket.observedPaste() }
        let restore = Task { await ticket.waitBeforeRestore() }
        let started = DispatchTime.now().uptimeNanoseconds
        let send = await ticket.confirmedReturnDeadline()
        XCTAssertNil(send)
        XCTAssertLessThan(DispatchTime.now().uptimeNanoseconds - started, 1_000_000_000)
        XCTAssertTrue(observation.current)
        blocked.signal()
        await restore.value
        let confirmed = await evidence.value
        XCTAssertTrue(confirmed)
        let repeated = await ticket.confirmedReturnDeadline()
        XCTAssertNil(repeated)
    }

    @MainActor
    func testRestorationAndConfirmationSettleOnTimeoutEvenWithoutAnAXResponse() async {
        let recorder = Recorder()
        let ticket = SubmissionReceipt()
        ticket.submit(
            observing: PasteObservation(duration: .milliseconds(110)) { recorder.record($0) })
        let restore = Task { await ticket.waitBeforeRestore() }
        let send = Task { await ticket.confirmedReturnDeadline() }
        let evidence = await ticket.observedPaste()
        await restore.value
        let deadline = await send.value
        XCTAssertNil(deadline)
        XCTAssertFalse(evidence)
        XCTAssertEqual(recorder.results, [false])
    }

    @MainActor
    func testTimelyReturnRequiresConfirmedEvidence() async {
        for accepted in [false, true] {
            let observation = PasteObservation(duration: .seconds(2)) { _ in }
            let ticket = SubmissionReceipt()
            ticket.submit(observing: observation)
            observation.observe { _ in accepted ? .observed : .rejected }
            let allowed = await ticket.confirmedReturnDeadline()
            XCTAssertEqual(allowed != nil, accepted)
        }
    }
}

extension PasteObservationTests {
    @MainActor
    func testDeferredEditorCanConfirmOnceAfterTheReturnWindow() async {
        let recorder = Recorder()
        let observation = PasteObservation(duration: .seconds(3)) { recorder.record($0) }
        let receipt = SubmissionReceipt()
        receipt.submit(observing: observation)
        observation.observe { _ in recorder.next() < 3 ? .unchanged : .observed }
        let next = Task { await receipt.waitBeforeNextWrite() }
        let restore = Task { await receipt.waitBeforeRestore() }
        let send = await receipt.confirmedReturnDeadline()
        XCTAssertNil(send)
        XCTAssertTrue(receipt.awaitingPaste)
        let accepted = await receipt.observedPaste()
        await next.value
        await restore.value
        XCTAssertTrue(accepted)
        XCTAssertFalse(receipt.awaitingPaste)
        XCTAssertEqual(recorder.results, [true])
        XCTAssertEqual(recorder.calls, 3)
    }

    @MainActor
    func testMismatchAfterUnchangedSelectionIsTerminal() async {
        let recorder = Recorder()
        let observation = PasteObservation(duration: .seconds(3)) { recorder.record($0) }
        observation.observe { _ in recorder.next() == 1 ? .unchanged : .rejected }
        let accepted = await observation.confirmation()
        XCTAssertFalse(accepted)
        XCTAssertEqual(recorder.results, [false])
        XCTAssertEqual(recorder.calls, 2)
    }
}

extension PasteObservationTests {
    @MainActor
    func testDelayedChangeCanStillAuthorizeReturnInsideOriginalWindow() async {
        let recorder = Recorder()
        let observation = PasteObservation(duration: .milliseconds(2400)) { recorder.record($0) }
        let ticket = SubmissionReceipt()
        ticket.submit(observing: observation)
        let posted = DispatchTime.now()
        observation.observe { _ in
            DispatchTime.now() >= posted + .milliseconds(330) ? .observed : .unchanged
        }
        let deadline = await ticket.confirmedReturnDeadline()
        XCTAssertNotNil(deadline, "second read missed a timely change")
        XCTAssertLessThan(DispatchTime.now(), posted + .milliseconds(550))
        let confirmed = await ticket.observedPaste()
        XCTAssertTrue(confirmed)
        XCTAssertEqual(recorder.results, [true])
    }
}

extension PasteObservationTests {
    @MainActor
    func testChangeSignalOnlyAdvancesTheFullCheck() async {
        let recorder = Recorder()
        let observation = PasteObservation(duration: .milliseconds(2400)) { recorder.record($0) }
        let ticket = SubmissionReceipt()
        ticket.submit(observing: observation)
        let since = DispatchTime.now()
        observation.observe(changed: { true }) { _ in recorder.next() == 1 ? .unchanged : .rejected
        }
        let deadline = await ticket.confirmedReturnDeadline()
        XCTAssertNil(deadline)
        XCTAssertLessThan(DispatchTime.now(), since + .milliseconds(420))
        XCTAssertEqual(recorder.results, [false])
        XCTAssertEqual(recorder.calls, 2)
    }
}

extension PasteObservationTests {
    @MainActor
    func testTransientCursorChangeDoesNotExhaustTheReturnWindow() async {
        // A layout or selection notification can precede actual insertion.
        // Metadata alone cannot authorize Return, or use up the only chance
        // to prove the later insertion.
        let recorder = Recorder()
        let post = DispatchTime.now()
        let proof = PasteObservation(duration: .milliseconds(2400)) { recorder.record($0) }
        let ticket = SubmissionReceipt()
        ticket.submit(observing: proof)
        proof.observe(changed: { true }) { _ in
            _ = recorder.next()
            return DispatchTime.now() < post + .milliseconds(350) ? .unchanged : .observed
        }
        let deadline = await ticket.confirmedReturnDeadline()
        XCTAssertNotNil(deadline, "an early cursor hint consumed the proof opportunity")
        if let deadline {
            XCTAssertGreaterThanOrEqual(DispatchTime.now(), post + .milliseconds(350))
            XCTAssertLessThan(DispatchTime.now(), deadline)
        }
        let observed = await ticket.observedPaste()
        XCTAssertTrue(observed)
        XCTAssertEqual(recorder.results, [true])
        XCTAssertLessThanOrEqual(recorder.calls, 4)
    }
}

extension PasteObservationTests {
    @MainActor
    func testSlowCursorHintLeavesTimeForTheExactRead() async {
        let recorder = Recorder()
        let post = DispatchTime.now()
        let proof = PasteObservation(duration: .milliseconds(2400)) { recorder.record($0) }
        let ticket = SubmissionReceipt()
        ticket.submit(observing: proof)
        proof.observe(changed: {
            // An AX call can occupy its full 60 ms messaging budget, plus
            // local scheduling and decoding. This is never proof of a paste.
            Thread.sleep(forTimeInterval: 0.066)
            return true
        }) { _ in
            _ = recorder.next()
            return DispatchTime.now() < post + .milliseconds(355) ? .unchanged : .observed
        }
        let deadline = await ticket.confirmedReturnDeadline()
        XCTAssertNotNil(deadline, "a full second hint consumed all the remaining time")
        if let deadline { XCTAssertLessThan(DispatchTime.now(), deadline) }
        let observed = await ticket.observedPaste()
        XCTAssertTrue(observed)
        XCTAssertEqual(recorder.results, [true])
        XCTAssertLessThanOrEqual(recorder.calls, 4)
    }
}

extension PasteObservationTests {
    // Run the simulated editor on its own clock. Darwin can coalesce a
    // 110 ms Thread.sleep to >250 ms. Such a reply MUST fail to authorize
    // Return. The hosted receipt-clock experiment retains the sleep control.
    private static func reply(after milliseconds: Int) {
        let start = DispatchTime.now()
        let earliest = start + .milliseconds(milliseconds)
        let ready = DispatchSemaphore(value: 0)
        let response = DispatchSource.makeTimerSource(
            flags: .strict, queue: .global(qos: .userInitiated))
        response.setEventHandler { ready.signal() }
        response.schedule(deadline: earliest)
        response.activate()
        defer { response.cancel() }
        XCTAssertEqual(ready.wait(timeout: start + .seconds(2)), .success)
        XCTAssertGreaterThanOrEqual(DispatchTime.now(), earliest)
    }

    @MainActor
    func testReturnBudgetIncludesTheActualCostOfTheExactRead() async {
        let recorder = Recorder()
        let start = DispatchTime.now()
        let proof = PasteObservation(duration: .milliseconds(2400)) { recorder.record($0) }
        let ticket = SubmissionReceipt()
        ticket.submit(observing: proof)
        // Selection appeared early, but two subsequent calls to read the
        // selection and verify the text can take more than 105 ms in total.
        proof.observe(changed: { true }) { _ in
            _ = recorder.next()
            if DispatchTime.now() < start + .milliseconds(355) { return .unchanged }
            Self.reply(after: 120)
            return .observed
        }
        let allowed = await ticket.confirmedReturnDeadline()
        XCTAssertNotNil(allowed, "time reserved for proof excluded actual read cost")
        if let allowed { XCTAssertLessThan(DispatchTime.now(), allowed) }
        let observed = await ticket.observedPaste()
        XCTAssertTrue(observed)
        XCTAssertEqual(recorder.results, [true])
        XCTAssertLessThanOrEqual(recorder.calls, 4)
    }
}

extension PasteObservationTests {
    @MainActor
    func testExpensiveExactReadAfterDeadlineStillConfirmsButCannotSend() async {
        let recorder = Recorder()
        let proof = PasteObservation(duration: .milliseconds(2400)) { recorder.record($0) }
        let start = DispatchTime.now()
        let ticket = SubmissionReceipt()
        ticket.submit(observing: proof)
        proof.observe(changed: { true }) { _ in
            _ = recorder.next()
            if DispatchTime.now() < start + .milliseconds(355) { return .unchanged }
            Self.reply(after: 205)
            return .observed
        }
        let allowed = await ticket.confirmedReturnDeadline()
        XCTAssertNil(allowed)
        let observed = await ticket.observedPaste()
        XCTAssertTrue(observed)
        XCTAssertEqual(recorder.results, [true])
        XCTAssertLessThanOrEqual(recorder.calls, 4)
        let again = await ticket.confirmedReturnDeadline()
        XCTAssertNil(again)
    }

    @MainActor
    func testEarlyReservationPreservesLateButTimelyInsertion() async {
        let recorder = Recorder()
        let start = DispatchTime.now()
        let proof = PasteObservation(duration: .milliseconds(2400)) { recorder.record($0) }
        let ticket = SubmissionReceipt()
        ticket.submit(observing: proof)
        proof.observe(changed: { true }) { _ in
            _ = recorder.next()
            return DispatchTime.now() < start + .milliseconds(432) ? .unchanged : .observed
        }
        let allowed = await ticket.confirmedReturnDeadline()
        XCTAssertNotNil(allowed)
        if let allowed { XCTAssertLessThan(DispatchTime.now(), allowed) }
        XCTAssertEqual(recorder.results, [true])
        XCTAssertLessThanOrEqual(recorder.calls, 4)
    }
}

extension PasteObservationTests {
    func testConfirmationCannotGetAheadOfObservedOutcome() async {
        let inside = DispatchSemaphore(value: 0)
        let hold = DispatchSemaphore(value: 0)
        let finished = DispatchSemaphore(value: 0)
        let proof = PasteObservation(duration: .seconds(2)) { _ in
            inside.signal()
            _ = hold.wait(timeout: .now() + 2)
            finished.signal()
        }
        proof.observe { _ in .observed }
        XCTAssertEqual(inside.wait(timeout: .now() + 1), .success)
        XCTAssertFalse(proof.current)
        DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(80)) {
            hold.signal()
        }
        let matching = await proof.confirmation()
        XCTAssertTrue(matching)
        XCTAssertEqual(finished.wait(timeout: .now()), .success, "Outcome still unpublished")
    }
}

extension PasteObservationTests {
    @MainActor
    func testRestartedWritersCannotEscapeAnEarlierPaste() async {
        let first = SubmissionReceipt()
        let outcome = Recorder()
        let observation = PasteObservation(duration: .seconds(3)) { outcome.record($0) }
        first.submit(observing: observation)
        // A waiting dictation can be cancelled and replaced several times
        // before the receiving editor gets around to reading the first one.
        var entered = 0
        var writers = [Task<Bool, Never>]()
        for _ in 0..<32 {
            writers.last?.cancel()
            writers.append(
                Task { @MainActor in
                    entered += 1
                    await first.waitBeforeNextWrite()
                    return first.awaitingPaste
                })
        }
        while entered < writers.count { await Task.yield() }
        observation.observe { _ in .observed }
        var early = 0
        for writer in writers where await writer.value { early += 1 }
        XCTAssertEqual(early, 0, "A restart tried to replace a pending clipboard")
        XCTAssertEqual(outcome.results, [true])
    }

    func testFailedPublicationCannotStrandAnEarlierClipboardSnapshot() {
        final class Bytes {}
        let owner = PasteRestoration<Bytes>()
        weak var released: Bytes?
        do {
            let original = Bytes()
            released = original
            owner.published(count: 4, original: original, restore: true)
        }
        XCTAssertNotNil(released)
        do {
            let transferred = owner.original(currentCount: 4) {
                XCTFail()
                return Bytes()
            }
            XCTAssertTrue(transferred === released)
            // The immediate replacement was rejected before a new task was armed.
        }
        XCTAssertNil(released)
        XCTAssertNil(owner.takeForRestore(expectedCount: 4, currentCount: 4))
    }
}

extension PasteObservationTests {
    func testPasteWithoutAXRangeProtectsOnlyItsOwnRevision() {
        let ownership = PasteRestoration<String>()
        func unwantedClipboardAccess() -> Int {
            XCTFail("Unexpected IPC before any pending read")
            return 0
        }
        XCTAssertNil(ownership.remaining(for: unwantedClipboardAccess()))
        let start = DispatchTime(uptimeNanoseconds: 10_000_000_000)
        for rollback in [false, true] {
            for change in 1...200 {
                ownership.published(count: change, original: "before", restore: rollback)
                ownership.protectUnobserved(count: change, posted: start)
                XCTAssertNil(ownership.remaining(for: change + 1, now: start))
                XCTAssertEqual(ownership.remaining(for: change, now: start), 1_500_000_000)
                XCTAssertEqual(
                    ownership.remaining(for: change, now: start + .milliseconds(1100)), 400_000_000)
                XCTAssertNil(ownership.remaining(for: change, now: start + .milliseconds(1500)))
                XCTAssertNil(ownership.remaining(for: change, now: start + .seconds(2)))
                XCTAssertEqual(ownership.claim(currentCount: change), rollback ? "before" : nil)
                XCTAssertNil(ownership.remaining(for: change, now: start))
            }
        }
    }
}
