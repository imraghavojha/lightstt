import Foundation
import LightTTSCore
import LightTTSRuntime
import XCTest

@testable import LightTTS

@MainActor
private final class TakeDriver: EngineClientFactory, EngineClient, InsertionServicing {
    let request = ModelSession.Request(
        model: Model(id: "test", name: "First", engine: "fixture"),
        configuration: EngineConfiguration(modelID: "test", language: "en"))
    let raw: [Float] = [0.25, -0.125, 0.5, 0.0625]
    let ticket = FocusTicket { FocusResult(target: nil, disposition: .unavailable) }
    lazy var service = TranscriptionService(
        factory: self, scheduler: NativeTranscriptionScheduler())
    var failLoad = false
    var failRequest = false
    var text = "e\u{301} 🌱\nLine 2"
    var onReply: (() -> Void)?
    var onDelivery: (() -> Void)?
    var outcome = InsertionOutcome(delivery: .posted)
    var submissions = 0
    var saved = [(HistoryEntry, [Float]?)]()
    var stages = [RecordingSession.Stage]()
    var claims = 0

    func make(model: Bool = true, archive: Bool = true, timingGap: InputClock.Interval = .none)
        -> StoppedTake
    {
        StoppedTake(
            request: model ? request : nil, focus: ticket, autoPaste: true, inputName: "Test",
            started: Date(), processingStart: ProcessInfo.processInfo.systemUptime,
            samples: PCM16k(samples: raw), archiveAudio: archive ? PCM16k(samples: raw) : nil,
            timingGap: timingGap
        ) { [unowned self] in saved.append(($0, $1?.samples)) }
    }

    func run(_ take: StoppedTake) async throws -> StoppedTake.Result {
        try await take.run(
            engine: service, insertion: self, fixtureOnly: false, isCurrent: { true },
            stage: {
                self.stages.append($0)
                return true
            },
            claim: {
                self.claims += 1
                return true
            })
    }

    func load(
        _ configuration: EngineConfiguration, onCrash: @escaping @MainActor @Sendable () -> Void
    ) async throws -> any EngineClient {
        if failLoad { throw CocoaError(.fileNoSuchFile) }
        XCTAssertEqual(request.configuration, configuration)
        return self
    }
    func terminate() {}
    func transcribe(_ audio: PCM16k) async throws -> String {
        onReply?()
        if failRequest { throw CocoaError(.fileReadCorruptFile) }
        return text
    }

    func captureAtStop() -> FocusTicket { ticket }
    func deliver(
        _ text: String, to focus: FocusTicket, autoPaste: Bool,
        isCurrent: @escaping @MainActor () -> Bool
    ) async -> InsertionOutcome {
        XCTAssertTrue(text.utf8.elementsEqual(self.text.utf8))
        XCTAssertTrue(autoPaste && isCurrent())
        if outcome.delivery == .posted {
            submissions += 1
            focus.receipt.submit()
            focus.receipt.submit()
        }
        onDelivery?()
        return outcome
    }
}

@MainActor
final class StoppedTakeTests: XCTestCase {
    func testMissingModelFailedLoadAndFailedInferencePreserveOnlyOriginalAudio() async {
        for fault in 0..<3 {
            let driver = TakeDriver()
            defer { driver.service.shutdown() }
            driver.failLoad = fault == 1
            driver.failRequest = fault == 2
            let take = driver.make(model: fault != 0)
            do {
                _ = try await driver.run(take)
                XCTFail("unexpected success")
            } catch {
                XCTAssertTrue(take.retire(recover: true))
            }
            XCTAssertFalse(take.retire(recover: true))
            XCTAssertEqual(driver.claims, 0)
            XCTAssertEqual(driver.submissions, 0)
            XCTAssertEqual(driver.saved.count, 1)
            XCTAssertEqual(driver.saved.first?.0.text, "")
            XCTAssertEqual(driver.saved.first?.0.mode, "Transcription failed")
            XCTAssertEqual(driver.saved.first?.1, driver.raw)
        }
    }

    func testCancelledAndTimedOutTakeRejectLateInferenceAndReceipts() async {
        for timeout in [false, true] {
            let driver = TakeDriver()
            defer {
                driver.onReply = nil
                driver.service.shutdown()
            }
            let take = driver.make()
            driver.onReply = { XCTAssertEqual(take.retire(recover: timeout), timeout) }
            do {
                _ = try await driver.run(take)
                XCTFail("late reply delivered")
            } catch { XCTAssertTrue(error is CancellationError) }
            driver.ticket.receipt.submit()
            XCTAssertEqual(driver.claims, 0)
            XCTAssertEqual(driver.saved.count, timeout ? 1 : 0)
        }
    }

    func testSubmissionBeforeCancelIsRetainedExactlyOnce() async {
        let driver = TakeDriver()
        defer {
            driver.onDelivery = nil
            driver.service.shutdown()
        }
        let take = driver.make()
        driver.onDelivery = { XCTAssertFalse(take.retire(recover: false)) }
        do {
            _ = try await driver.run(take)
            XCTFail("stale UI outcome")
        } catch { XCTAssertTrue(error is CancellationError) }
        XCTAssertEqual(driver.stages, [.loading, .processing])
        XCTAssertEqual(driver.claims, 1)
        XCTAssertEqual(driver.submissions, 1)
        XCTAssertEqual(driver.saved.count, 1)
        XCTAssertEqual(driver.saved.first?.0.text, driver.text)
        XCTAssertEqual(driver.saved.first?.1, driver.raw)
        XCTAssertFalse(take.retire(recover: true))
    }

    func testClipboardConflictAndTimeoutAfterRecognitionCannotProduceDuplicates() async {
        for timeout in [false, true] {
            let driver = TakeDriver()
            defer {
                driver.onDelivery = nil
                driver.service.shutdown()
            }
            let take = driver.make()
            driver.outcome = InsertionOutcome(delivery: .historyOnly)
            if timeout { driver.onDelivery = { XCTAssertTrue(take.retire(recover: true)) } }
            do {
                _ = try await driver.run(take)
                XCTAssertFalse(timeout)
            } catch { XCTAssertTrue(timeout && error is CancellationError) }
            do {
                _ = try await driver.run(take)
                XCTFail("second run succeeded")
            } catch { XCTAssertTrue(error is CancellationError) }
            XCTAssertFalse(take.retire(recover: true))
            driver.ticket.receipt.submit()
            XCTAssertEqual(driver.submissions, 0)
            XCTAssertEqual(driver.saved.count, 1)
            XCTAssertEqual(driver.saved.first?.0.text, driver.text)
            XCTAssertEqual(driver.saved.first?.1, driver.raw)
        }
    }

    func testNoSpeechAndTestInputsDoNotAddRecordings() async throws {
        let driver = TakeDriver()
        defer { driver.service.shutdown() }
        driver.text = ""
        let take = driver.make()
        guard case .noSpeech = try await driver.run(take) else { return XCTFail() }
        XCTAssertFalse(take.retire(recover: false))
        XCTAssertFalse(driver.make(archive: false).retire(recover: true))
        XCTAssertTrue(driver.saved.isEmpty)
        XCTAssertEqual(driver.claims, 0)
    }
}

extension StoppedTakeTests {
    func testCorroboratedInputGapsSurviveHistoryWithoutAlteringDeliveredContent() async throws {
        for gap in [InputClock.Interval.none, .atLeast10ms, .atLeast100ms, .atLeast1s] {
            let driver = TakeDriver()
            defer { driver.service.shutdown() }
            _ = try await driver.run(driver.make(timingGap: gap))
            XCTAssertEqual(driver.submissions, 1)
            XCTAssertEqual(driver.saved.count, 1)
            let value = try XCTUnwrap(driver.saved.first)
            let encoded = try JSONEncoder().encode(value.0)
            let decoded = try JSONDecoder().decode(HistoryEntry.self, from: encoded)
            XCTAssertEqual(decoded.inputGapMinimumMS, gap.minimumMilliseconds)
            XCTAssertEqual(decoded.text, driver.text)
            XCTAssertEqual(value.1, driver.raw)
            if gap == .none {
                XCTAssertFalse(
                    String(decoding: encoded, as: UTF8.self).contains("inputGapMinimumMS"))
            }
        }
    }

    func testFocusWarningBeforeOrAfterSubmissionKeepsOneFullEntryAndRecording() async throws {
        for posted in [true, false] {
            let driver = TakeDriver()
            defer { driver.service.shutdown() }
            driver.outcome = InsertionOutcome(
                delivery: posted ? .posted : .historyOnly, warning: "Focus changed")
            let take = driver.make()
            guard case .completed(let result) = try await driver.run(take) else {
                return XCTFail("Lost delivery outcome")
            }
            XCTAssertEqual(result, driver.outcome)
            XCTAssertEqual(driver.saved.count, 1)
            XCTAssertEqual(driver.saved.first?.0.text, driver.text)
            XCTAssertEqual(driver.saved.first?.1, driver.raw)
            XCTAssertEqual(driver.submissions, posted ? 1 : 0)
            XCTAssertFalse(take.retire(recover: true))
        }
    }
}
