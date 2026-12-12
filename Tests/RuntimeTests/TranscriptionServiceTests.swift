import Foundation
import LightTTSRuntime
import XCTest

@MainActor
private final class TestEngine: EngineClient {
    var terminations = 0
    var failure: Error?
    var pending: CheckedContinuation<String, Error>?
    var started: CheckedContinuation<Void, Never>?
    var suspend = false
    var terminationWaiter: CheckedContinuation<Void, Never>?

    func transcribe(_ audio: PCM16k) async throws -> String {
        if let failure { throw failure }
        if suspend {
            return try await withCheckedThrowingContinuation { continuation in
                pending = continuation
                started?.resume()
                started = nil
            }
        }
        return "text"
    }

    func waitUntilStarted() async {
        if pending != nil { return }
        await withCheckedContinuation { started = $0 }
    }

    func terminate() {
        terminations += 1
        terminationWaiter?.resume()
        terminationWaiter = nil
    }

    func waitUntilTerminated() async {
        if terminations > 0 { return }
        await withCheckedContinuation { terminationWaiter = $0 }
    }
}

@MainActor
private final class TestFactory: EngineClientFactory {
    struct Request {
        let configuration: EngineConfiguration
        let crash: @MainActor @Sendable () -> Void
        let continuation: CheckedContinuation<any EngineClient, Error>
    }
    var requests: [Request] = []
    var waiters: [(Int, CheckedContinuation<Void, Never>)] = []
    var cancellations = 0
    var cancellationWaiter: CheckedContinuation<Void, Never>?

    func load(
        _ configuration: EngineConfiguration, onCrash: @escaping @MainActor @Sendable () -> Void
    ) async throws -> any EngineClient {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                requests.append(
                    Request(
                        configuration: configuration, crash: onCrash, continuation: continuation))
                let ready = waiters.filter { $0.0 <= requests.count }
                waiters.removeAll { $0.0 <= requests.count }
                for (_, waiter) in ready { waiter.resume() }
            }
        } onCancel: {
            Task { @MainActor in
                self.cancellations += 1
                self.cancellationWaiter?.resume()
                self.cancellationWaiter = nil
            }
        }
    }

    func waitForCancellation() async {
        if cancellations > 0 { return }
        await withCheckedContinuation { cancellationWaiter = $0 }
    }

    func waitForRequests(_ count: Int) async {
        if requests.count >= count { return }
        await withCheckedContinuation { waiters.append((count, $0)) }
    }
}

@MainActor
final class TranscriptionServiceTests: XCTestCase {
    private let a = EngineConfiguration(modelID: "model", language: "en")
    private let b = EngineConfiguration(modelID: "model", language: "fr")
    private let audio = PCM16k(samples: [0.1])

    func testSpeculativeLoadFailureAndCrashAreReported() async throws {
        struct Failure: LocalizedError {
            var errorDescription: String? { "load failed" }
        }
        let factory = TestFactory()
        var failures: [String] = []
        let reported = expectation(description: "load failure reported")
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler()) {
            failures.append($0)
            if failures.count == 1 { reported.fulfill() }
        }
        service.warm(a)
        await factory.waitForRequests(1)
        factory.requests[0].continuation.resume(throwing: Failure())
        await fulfillment(of: [reported], timeout: 2)
        XCTAssertEqual(failures, ["load failed"])
        service.warm(a)
        await factory.waitForRequests(2)
        factory.requests[1].continuation.resume(returning: TestEngine())
        try await service.prepare(a)
        factory.requests[1].crash()
        XCTAssertEqual(failures.last, "Speech engine exited unexpectedly. Try recording again.")
    }

    func testWarmReuseConfigurationIdentityAndStaleCompletion() async throws {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        service.warm(a)
        service.warm(a)
        await factory.waitForRequests(1)
        XCTAssertEqual(factory.requests.count, 1)
        let first = TestEngine()
        service.warm(b)
        await factory.waitForRequests(2)
        factory.requests[0].continuation.resume(returning: first)
        let second = TestEngine()
        factory.requests[1].continuation.resume(returning: second)
        try await service.prepare(b)
        await first.waitUntilTerminated()
        XCTAssertEqual(first.terminations, 1)
        XCTAssertEqual(service.snapshot.loaded, b)
        factory.requests[0].crash()
        XCTAssertEqual(service.snapshot.loaded, b)
        factory.requests[1].crash()
        XCTAssertNil(service.snapshot.loaded)
        XCTAssertEqual(second.terminations, 1)
    }

    func testLoadAndInferenceFailuresClearState() async {
        struct Failure: Error {}
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        let load = Task { try await service.prepare(a) }
        await factory.waitForRequests(1)
        factory.requests[0].continuation.resume(throwing: Failure())
        do {
            try await load.value
            XCTFail("Expected load failure")
        } catch is Failure {} catch { XCTFail("Unexpected error: \(error)") }
        XCTAssertNil(service.snapshot.warming)
        let engine = TestEngine()
        engine.failure = Failure()
        let inference = Task { try await service.transcribe(audio, using: a, purpose: .live) }
        await factory.waitForRequests(2)
        factory.requests[1].continuation.resume(returning: engine)
        do {
            _ = try await inference.value
            XCTFail("Expected inference failure")
        } catch is Failure {} catch { XCTFail("Unexpected error: \(error)") }
        XCTAssertNil(service.snapshot.loaded)
        XCTAssertEqual(engine.terminations, 1)
    }

    func testIdleHistoryReusesLoadedConfiguration() async throws {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        service.warm(a)
        await factory.waitForRequests(1)
        let engine = TestEngine()
        factory.requests[0].continuation.resume(returning: engine)
        try await service.prepare(a)
        let result = try await service.transcribe(
            audio, using: a, purpose: .history(entryID: UUID()))
        XCTAssertEqual(result, "text")
        XCTAssertEqual(factory.requests.count, 1)
        XCTAssertEqual(engine.terminations, 0)
        XCTAssertEqual(service.snapshot.loaded, a)
    }

    func testCancelAndIndependentHistoryWorker() async throws {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        let live = Task { try await service.transcribe(audio, using: a, purpose: .live) }
        await factory.waitForRequests(1)
        let liveEngine = TestEngine()
        liveEngine.suspend = true
        factory.requests[0].continuation.resume(returning: liveEngine)
        await liveEngine.waitUntilStarted()
        let history = Task {
            try await service.transcribe(audio, using: a, purpose: .history(entryID: UUID()))
        }
        await factory.waitForRequests(2)
        let historyEngine = TestEngine()
        factory.requests[1].continuation.resume(returning: historyEngine)
        let historyResult = try await history.value
        XCTAssertEqual(historyResult, "text")
        XCTAssertEqual(historyEngine.terminations, 1)
        XCTAssertEqual(liveEngine.terminations, 0)
        live.cancel()
        liveEngine.pending?.resume(returning: "ignored")
        do {
            _ = try await live.value
            XCTFail("Expected cancellation")
        } catch is CancellationError {} catch { XCTFail("Unexpected error: \(error)") }
        XCTAssertNil(service.snapshot.loaded)
        XCTAssertEqual(liveEngine.terminations, 1)
    }

    func testCancellationDuringWarmDiscardsLateHelper() async {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        let task = Task { try await service.transcribe(audio, using: a, purpose: .live) }
        await factory.waitForRequests(1)
        task.cancel()
        let engine = TestEngine()
        factory.requests[0].continuation.resume(returning: engine)
        do {
            _ = try await task.value
            XCTFail("Expected cancellation")
        } catch is CancellationError {} catch { XCTFail("Unexpected error: \(error)") }
        await engine.waitUntilTerminated()
        XCTAssertNil(service.snapshot.loaded)
        XCTAssertEqual(engine.terminations, 1)
    }

    func testSolePrepareCancellationCancelsLoadAndDiscardsLateHelper() async {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        let preparation = Task { try await service.prepare(a) }
        await factory.waitForRequests(1)
        preparation.cancel()
        await factory.waitForCancellation()
        let engine = TestEngine()
        factory.requests[0].continuation.resume(returning: engine)
        do {
            try await preparation.value
            XCTFail("Expected cancellation")
        } catch is CancellationError {} catch { XCTFail("Unexpected error: \(error)") }
        XCTAssertNil(service.snapshot.loaded)
        XCTAssertEqual(engine.terminations, 1)
    }

    func testCancellingOnePrepareKeepsSharedLoadAlive() async throws {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        let first = Task { try await service.prepare(a) }
        await factory.waitForRequests(1)
        var second: Task<Void, Error>!
        await withCheckedContinuation { (started: CheckedContinuation<Void, Never>) in
            second = Task { @MainActor in
                started.resume()
                try await service.prepare(a)
            }
        }
        first.cancel()
        let engine = TestEngine()
        factory.requests[0].continuation.resume(returning: engine)
        do {
            try await first.value
            XCTFail("Expected cancellation")
        } catch is CancellationError {} catch { XCTFail("Unexpected error: \(error)") }
        try await second.value
        XCTAssertEqual(service.snapshot.loaded, a)
        XCTAssertEqual(engine.terminations, 0)
        service.shutdown()
    }

    func testShutdownCancelsHistoryLoadAndDiscardsLateHelper() async {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        let history = Task {
            try await service.transcribe(audio, using: a, purpose: .history(entryID: UUID()))
        }
        await factory.waitForRequests(1)
        service.shutdown()
        await factory.waitForCancellation()
        let engine = TestEngine()
        factory.requests[0].continuation.resume(returning: engine)
        do {
            _ = try await history.value
            XCTFail("Expected cancellation")
        } catch is CancellationError {} catch { XCTFail("Unexpected error: \(error)") }
        XCTAssertEqual(engine.terminations, 1)
    }

    func testReuseDoesNotResetIdleTimeoutAndDoneIsNotIdle() async throws {
        let factory = TestFactory()
        let scheduler = ManualScheduler()
        let service = TranscriptionService(factory: factory, scheduler: scheduler)
        let battery = ModelResidencyPolicy(keepLoaded: true, onACPower: false, unloadAfter: 10)
        service.updateResidency(policy: battery, phase: .idle)
        let preparation = Task { try await service.prepare(a) }
        await factory.waitForRequests(1)
        let engine = TestEngine()
        factory.requests[0].continuation.resume(returning: engine)
        try await preparation.value
        scheduler.advance(by: 9)
        service.warm(a)
        scheduler.advance(by: 1)
        XCTAssertNil(service.snapshot.loaded)
        XCTAssertEqual(engine.terminations, 1)

        service.updateResidency(policy: battery, phase: .done)
        let next = Task { try await service.prepare(a) }
        await factory.waitForRequests(2)
        let second = TestEngine()
        factory.requests[1].continuation.resume(returning: second)
        try await next.value
        scheduler.advance(by: 100)
        XCTAssertEqual(service.snapshot.loaded, a)
        service.shutdown()
    }

    func testBatteryWithoutKeepLoadedUnloadsAfterInferenceDuringProcessing() async throws {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        service.updateResidency(
            policy: ModelResidencyPolicy(keepLoaded: false, onACPower: false, unloadAfter: 10),
            phase: .processing(.transcribing))
        let inference = Task { try await service.transcribe(audio, using: a, purpose: .live) }
        await factory.waitForRequests(1)
        let engine = TestEngine()
        factory.requests[0].continuation.resume(returning: engine)
        let result = try await inference.value
        XCTAssertEqual(result, "text")
        XCTAssertNil(service.snapshot.loaded)
        XCTAssertEqual(engine.terminations, 1)
    }

    func testResidencyTransitionsAndUseReset() async throws {
        let factory = TestFactory()
        let scheduler = ManualScheduler()
        let service = TranscriptionService(factory: factory, scheduler: scheduler)
        let battery = ModelResidencyPolicy(keepLoaded: true, onACPower: false, unloadAfter: 10)
        let ac = ModelResidencyPolicy(keepLoaded: false, onACPower: true, unloadAfter: 10)
        let noKeep = ModelResidencyPolicy(keepLoaded: false, onACPower: false, unloadAfter: 10)
        service.updateResidency(policy: battery, phase: .idle)
        let preparation = Task { try await service.prepare(a) }
        await factory.waitForRequests(1)
        let engine = TestEngine()
        factory.requests[0].continuation.resume(returning: engine)
        try await preparation.value
        scheduler.advance(by: 9)
        let result = try await service.transcribe(audio, using: a, purpose: .live)
        XCTAssertEqual(result, "text")
        scheduler.advance(by: 9)
        XCTAssertEqual(service.snapshot.loaded, a)
        service.updateResidency(policy: ac, phase: .idle)
        scheduler.advance(by: 100)
        XCTAssertEqual(service.snapshot.loaded, a)
        service.updateResidency(policy: noKeep, phase: .recording)
        scheduler.advance(by: 100)
        XCTAssertEqual(service.snapshot.loaded, a)
        service.updateResidency(policy: noKeep, phase: .idle)
        XCTAssertNil(service.snapshot.loaded)
        XCTAssertEqual(engine.terminations, 1)

        service.updateResidency(policy: battery, phase: .recording)
        let next = Task { try await service.prepare(a) }
        await factory.waitForRequests(2)
        let second = TestEngine()
        factory.requests[1].continuation.resume(returning: second)
        try await next.value
        scheduler.advance(by: 100)
        XCTAssertEqual(service.snapshot.loaded, a)
        service.updateResidency(policy: battery, phase: .idle)
        scheduler.advance(by: 10)
        XCTAssertNil(service.snapshot.loaded)
        XCTAssertEqual(second.terminations, 1)
    }

    func testInvalidationAndShutdownTerminateObsoleteWarm() async {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        service.warm(a)
        await factory.waitForRequests(1)
        service.invalidate(modelID: "other")
        XCTAssertEqual(service.snapshot.warming, a)
        service.invalidate(modelID: a.modelID)
        let engine = TestEngine()
        factory.requests[0].continuation.resume(returning: engine)
        service.warm(b)
        await factory.waitForRequests(2)
        service.shutdown()
        let other = TestEngine()
        factory.requests[1].continuation.resume(returning: other)
        await engine.waitUntilTerminated()
        await other.waitUntilTerminated()
        XCTAssertEqual(engine.terminations, 1)
        XCTAssertEqual(other.terminations, 1)
        XCTAssertNil(service.snapshot.loaded)
    }

    func testEnqueuedIdleTimerCannotUnloadUnderReplacementPolicy() async throws {
        let factory = TestFactory()
        let scheduler = ManualScheduler()
        let service = TranscriptionService(factory: factory, scheduler: scheduler)
        service.updateResidency(
            policy: .init(keepLoaded: true, onACPower: false, unloadAfter: 5), phase: .idle)
        let load = Task { try await service.prepare(a) }
        await factory.waitForRequests(1)
        let engine = TestEngine()
        factory.requests[0].continuation.resume(returning: engine)
        try await load.value
        scheduler.advance(by: 4)
        service.updateResidency(
            policy: .init(keepLoaded: true, onACPower: false, unloadAfter: 60), phase: .idle)
        // RunLoop callback already enqueued its MainActor action before cancel.
        scheduler.advance(by: 1, includingCancelled: true)
        XCTAssertEqual(service.snapshot.loaded, a)
        XCTAssertEqual(engine.terminations, 0)
        scheduler.advance(by: 59)
        XCTAssertEqual(engine.terminations, 1)
        XCTAssertNil(service.snapshot.loaded)
    }

    func testLateCrashAfterLoadFailureIsReportedOnlyOnce() async {
        let factory = TestFactory()
        var failures = 0
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler()) { _ in
            failures += 1
        }
        let load = Task { try await service.prepare(a) }
        await factory.waitForRequests(1)
        factory.requests[0].continuation.resume(throwing: CocoaError(.fileReadCorruptFile))
        _ = await load.result
        factory.requests[0].crash()
        XCTAssertEqual(failures, 1)
    }

    func testShutdownIsTerminalEvenForDelayedCatalogCallback() async {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        service.shutdown()
        service.warm(a)
        XCTAssertNil(service.snapshot.warming)
        service.shutdown()
    }

    func testSelectingMultipleModelsDuringStopCompletesOriginalThenLoadsLatest() async throws {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        let power = ModelResidencyPolicy(keepLoaded: true, onACPower: true, unloadAfter: 300)
        service.updateResidency(policy: power, phase: .processing(.loadingModel))
        let inference = Task { try await service.transcribe(audio, using: a, purpose: .live) }
        await factory.waitForRequests(1)
        service.select(b)
        XCTAssertEqual(service.snapshot.warming, a)
        let engine = TestEngine()
        engine.suspend = true
        factory.requests[0].continuation.resume(returning: engine)
        await engine.waitUntilStarted()
        service.updateResidency(policy: power, phase: .processing(.transcribing))
        let next = EngineConfiguration(modelID: "another", language: "en")
        service.select(nil)
        service.select(next)
        XCTAssertEqual(service.snapshot.loaded, a)
        XCTAssertEqual(engine.terminations, 0)
        engine.pending?.resume(returning: "complete")
        let result = try await inference.value
        XCTAssertEqual(result, "complete")
        service.updateResidency(policy: power, phase: .done)
        XCTAssertEqual(engine.terminations, 1)
        XCTAssertEqual(service.snapshot.warming, next)
        await factory.waitForRequests(2)
        XCTAssertEqual(factory.requests.count, 2)
        XCTAssertEqual(factory.requests[1].configuration, next)
        let replacement = TestEngine()
        factory.requests[1].continuation.resume(returning: replacement)
        try await service.prepare(next)
        factory.requests[0].crash()
        XCTAssertEqual(service.snapshot.loaded, next)
        service.select(next)
        XCTAssertEqual(replacement.terminations, 0)
        service.shutdown()
    }

    func testDeferredSelectionOnBatteryRespectsResidencyAndColdStart() async throws {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        let battery = ModelResidencyPolicy(keepLoaded: true, onACPower: false, unloadAfter: 60)
        service.updateResidency(policy: battery, phase: .recording)
        service.select(a)
        await factory.waitForRequests(1)
        let engine = TestEngine()
        factory.requests[0].continuation.resume(returning: engine)
        try await service.prepare(a)
        service.updateResidency(policy: battery, phase: .processing(.transcribing))
        service.select(b)
        service.updateResidency(policy: battery, phase: .idle)
        XCTAssertEqual(engine.terminations, 1)
        XCTAssertNil(service.snapshot.loaded)
        XCTAssertNil(service.snapshot.warming)
        service.updateResidency(policy: battery, phase: .starting)
        service.select(b)
        XCTAssertEqual(service.snapshot.warming, b)
        await factory.waitForRequests(2)
        factory.requests[1].continuation.resume(returning: TestEngine())
        try await service.prepare(b)
        service.shutdown()
    }

    func testRecordingOvertakesBorrowedHistoryWithoutKillingEitherRequest() async throws {
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: ManualScheduler())
        service.warm(a)
        await factory.waitForRequests(1)
        let borrowed = TestEngine()
        borrowed.suspend = true
        factory.requests[0].continuation.resume(returning: borrowed)
        try await service.prepare(a)
        let background = Task {
            try await service.transcribe(audio, using: a, purpose: .history(entryID: UUID()))
        }
        await borrowed.waitUntilStarted()
        XCTAssertNil(service.snapshot.loaded)
        service.updateResidency(
            policy: .init(keepLoaded: true, onACPower: true, unloadAfter: 30), phase: .recording)
        service.select(b)
        await factory.waitForRequests(2)
        let live = TestEngine()
        factory.requests[1].continuation.resume(returning: live)
        let result = try await service.transcribe(audio, using: b, purpose: .live)
        XCTAssertEqual(result, "text")
        XCTAssertEqual(borrowed.terminations, 0)
        borrowed.pending?.resume(returning: "history")
        let transcript = try await background.value
        XCTAssertEqual(transcript, "history")
        XCTAssertEqual(borrowed.terminations, 1)
        XCTAssertEqual(live.terminations, 0)
        XCTAssertEqual(service.snapshot.loaded, b)
        service.shutdown()
    }
    func testOnlyRepeatedIdleReplacementsWaitAndOnlyLastStarts() async throws {
        let clock = ManualScheduler()
        let factory = TestFactory()
        let service = TranscriptionService(factory: factory, scheduler: clock)
        service.select(a)
        XCTAssertEqual(service.snapshot.warming, a)
        await factory.waitForRequests(1)
        service.select(b)
        let obsolete = TestEngine()
        factory.requests[0].continuation.resume(returning: obsolete)
        guard service.snapshot.warming == nil else {
            service.shutdown()
            return XCTFail("Launched an intermediate worker during a rapid selection change")
        }
        await obsolete.waitUntilTerminated()
        for i in 0..<6 {
            clock.advance(by: 0.04, includingCancelled: true)
            service.select(i.isMultiple(of: 2) ? a : b)
            XCTAssertNil(service.snapshot.warming)
        }
        clock.advance(by: 0.04, includingCancelled: true)
        XCTAssertNil(service.snapshot.warming)
        service.select(b)  // Duplicate preference notification cannot defer a load.
        clock.advance(by: 0.045, includingCancelled: true)
        XCTAssertEqual(service.snapshot.warming, b)
        await factory.waitForRequests(2)
        let replacement = TestEngine()
        XCTAssertEqual(factory.requests.map(\.configuration), [a, b])
        for request in factory.requests.dropFirst() {
            request.continuation.resume(returning: replacement)
        }
        try await service.prepare(b)
        XCTAssertEqual(service.snapshot.loaded, b)
        service.shutdown()
    }

    func testRecordingAndExplicitPreparationBypassSpeculativeDelay() async throws {
        let power = ModelResidencyPolicy(keepLoaded: true, onACPower: true, unloadAfter: 1)
        for beginRecording in [false, true] {
            let clock = ManualScheduler()
            let factory = TestFactory()
            let service = TranscriptionService(factory: factory, scheduler: clock)
            service.select(a)
            service.select(b)
            XCTAssertNil(service.snapshot.warming)
            if beginRecording {
                service.updateResidency(policy: power, phase: .starting)
                XCTAssertEqual(service.snapshot.warming, b)
            }
            let demand = Task { try await service.prepare(b) }
            await factory.waitForRequests(1)
            XCTAssertEqual(factory.requests[0].configuration, b)
            let live = TestEngine()
            factory.requests[0].continuation.resume(returning: live)
            try await demand.value
            clock.advance(by: 1, includingCancelled: true)
            XCTAssertEqual(factory.requests.count, 1)
            XCTAssertEqual(service.snapshot.loaded, b)
            service.shutdown()
        }
    }

    func testRetiredSpeculativeDelayCannotResurrectAWorker() async {
        for action in 0..<4 {
            let clock = ManualScheduler()
            let factory = TestFactory()
            let service = TranscriptionService(factory: factory, scheduler: clock)
            service.select(a)
            service.select(b)
            switch action {
            case 0: service.select(nil)
            case 1: service.shutdown()
            case 2: service.invalidate(modelID: b.modelID)
            default:
                service.updateResidency(
                    policy: .init(keepLoaded: true, onACPower: false, unloadAfter: 99), phase: .idle
                )
            }
            clock.advance(by: 1000, includingCancelled: true)
            XCTAssertNil(service.snapshot.warming)
            service.shutdown()
            await Task.yield()
            XCTAssertTrue(factory.requests.isEmpty)
        }
    }
}

/// The first load is controllable. Any additional worker completes right away,
/// so a duplicate load reports a count mismatch instead of hanging the test.
@MainActor private final class FirstLoadGate: EngineClientFactory {
    let first = TestFactory()
    var started: [EngineConfiguration] = []
    func load(
        _ configuration: EngineConfiguration, onCrash: @escaping @MainActor @Sendable () -> Void
    ) async throws -> any EngineClient {
        started.append(configuration)
        if started.count == 1 {
            return try await first.load(configuration, onCrash: onCrash)
        }
        return TestEngine()
    }
}

extension TranscriptionServiceTests {
    func testIdleHistoryCanJoinIdenticalWarmup() async throws {
        let gate = FirstLoadGate()
        let service = TranscriptionService(factory: gate, scheduler: ManualScheduler())
        service.select(a)
        await gate.first.waitForRequests(1)
        let engine = TestEngine()
        // Finish loading on the main actor's next turn. History is requested now.
        Task { @MainActor in gate.first.requests[0].continuation.resume(returning: engine) }
        let text = try await service.transcribe(audio, using: a, purpose: .history(entryID: UUID()))
        try await service.prepare(a)
        XCTAssertEqual(text, "text")
        XCTAssertEqual(service.snapshot.loaded, a)
        XCTAssertEqual(gate.started, [a])
        service.shutdown()
        XCTAssertEqual(engine.terminations, 1)
    }

    func testDismissalAndPowerEventsDoNotReplaceBorrowedHelper() async throws {
        let gate = FirstLoadGate()
        let service = TranscriptionService(factory: gate, scheduler: ManualScheduler())
        service.select(a)
        await gate.first.waitForRequests(1)
        let borrowed = TestEngine()
        borrowed.suspend = true
        gate.first.requests[0].continuation.resume(returning: borrowed)
        try await service.prepare(a)
        let history = Task {
            try await service.transcribe(audio, using: a, purpose: .history(entryID: UUID()))
        }
        await borrowed.waitUntilStarted()
        let battery = ModelResidencyPolicy(keepLoaded: true, onACPower: false, unloadAfter: 30)
        let ac = ModelResidencyPolicy(keepLoaded: true, onACPower: true, unloadAfter: 30)
        service.updateResidency(policy: ac, phase: .idle)
        service.select(a)
        service.updateResidency(policy: battery, phase: .idle)
        service.updateResidency(policy: ac, phase: .idle)
        service.select(a)
        XCTAssertNil(service.snapshot.warming)
        borrowed.pending?.resume(returning: "saved")
        let result = try await history.value
        XCTAssertEqual(result, "saved")
        try await service.prepare(a)
        XCTAssertEqual(gate.started, [a])
        XCTAssertEqual(borrowed.terminations, 0)
        XCTAssertEqual(service.snapshot.loaded, a)
        service.shutdown()
        XCTAssertEqual(borrowed.terminations, 1)
    }
}

extension TranscriptionServiceTests {
    func testCancellingHistoryLeavesTheInFlightSpeculativeLoadAlone() async throws {
        let gate = FirstLoadGate()
        let service = TranscriptionService(factory: gate, scheduler: ManualScheduler())
        service.select(a)
        await gate.first.waitForRequests(1)
        let entered = AsyncStream<Void>.makeStream()
        let attempt = Task {
            entered.continuation.yield()
            entered.continuation.finish()
            return try await service.transcribe(audio, using: a, purpose: .history(entryID: UUID()))
        }
        for await _ in entered.stream { break }
        attempt.cancel()
        do {
            _ = try await attempt.value
            XCTFail("Expected cancellation")
        } catch is CancellationError {}
        XCTAssertEqual(gate.first.cancellations, 0)
        XCTAssertEqual(service.snapshot.warming, a)
        let engine = TestEngine()
        gate.first.requests[0].continuation.resume(returning: engine)
        try await service.prepare(a)
        XCTAssertEqual(service.snapshot.loaded, a)
        XCTAssertEqual(gate.started, [a])
        service.shutdown()
    }

    func testSelectionChangeDoesNotStrandOrRetargetWaitingHistory() async throws {
        let gate = FirstLoadGate()
        let clock = ManualScheduler()
        let service = TranscriptionService(factory: gate, scheduler: clock)
        service.select(a)
        await gate.first.waitForRequests(1)
        let late = TestEngine()
        Task { @MainActor in
            service.select(b)
            gate.first.requests[0].continuation.resume(returning: late)
        }
        let text = try await service.transcribe(audio, using: a, purpose: .history(entryID: UUID()))
        XCTAssertEqual(text, "text")
        XCTAssertEqual(gate.started, [a, a])
        try await service.prepare(b)
        await late.waitUntilTerminated()
        XCTAssertEqual(late.terminations, 1)
        XCTAssertEqual(service.snapshot.loaded, b)
        XCTAssertEqual(gate.started, [a, a, b])
        service.shutdown()
    }

    func testHistoryCannotBorrowAStalledEngineFromALiveTake() async throws {
        let gate = FirstLoadGate()
        let service = TranscriptionService(factory: gate, scheduler: ManualScheduler())
        service.select(a)
        await gate.first.waitForRequests(1)
        let engine = TestEngine()
        engine.suspend = true
        Task { @MainActor in
            service.updateResidency(
                policy: .init(keepLoaded: true, onACPower: true, unloadAfter: 5), phase: .recording)
            gate.first.requests[0].continuation.resume(returning: engine)
        }
        let text = try await service.transcribe(audio, using: a, purpose: .history(entryID: UUID()))
        XCTAssertEqual(text, "text")
        XCTAssertNil(engine.pending)
        try await service.prepare(a)
        XCTAssertEqual(gate.started, [a, a])
        XCTAssertEqual(service.snapshot.loaded, a)
        service.shutdown()
    }
}
