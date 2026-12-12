import LightTTSRuntime
import XCTest

@MainActor
private final class CaptureFakeDriver: CaptureDriver {
    enum Failure: Error { case start }
    var timingGap = InputClock.Interval.none
    var receivedUID: String?
    var level: (@Sendable (Float) -> Void)?
    var stopCount = 0
    var shouldFail = false
    var held = false
    var reply: (@MainActor @Sendable (PCM16k) -> Void)?
    func finish(_ completion: @escaping @MainActor @Sendable (PCM16k) -> Void) {
        if held {
            reply = completion
            stopCount += 1
        } else {
            completion(stop())
        }
    }

    func start(deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void) throws {
        receivedUID = deviceUID
        level = onLevel
        if shouldFail { throw Failure.start }
    }

    func stop() -> PCM16k {
        stopCount += 1
        return PCM16k(samples: [0.25, -0.5])
    }
}

@MainActor
private final class CaptureFakeFactory: CaptureDriverFactory {
    var next: CaptureFakeDriver?
    weak var last: CaptureFakeDriver?

    func makeDriver() -> any CaptureDriver {
        let driver = next ?? CaptureFakeDriver()
        next = nil
        last = driver
        return driver
    }
}

@MainActor
final class CaptureServiceTests: XCTestCase {
    func testDelayedRepeatedDrainCannotAffectRestartOrEscape() async throws {
        for cancel in [true, false] {
            let factory = CaptureFakeFactory()
            let service = CaptureService(factory: factory)
            var all = [CapturedAudio]()
            var meter = [Float]()
            try service.start(deviceUID: "old") { meter.append($0) }
            let old = try XCTUnwrap(factory.last)
            old.held = true
            service.finish { if let audio = $0 { all.append(audio) } }
            XCTAssertEqual(old.stopCount, 1)
            let reply = try XCTUnwrap(old.reply)
            if cancel { service.cancel() }
            try service.start(deviceUID: "new") { meter.append($0) }
            old.level?(0.9)
            reply(PCM16k(samples: [0.1]))
            let next = try XCTUnwrap(factory.last)
            next.held = true
            service.finish { if let audio = $0 { all.append(audio) } }
            reply(PCM16k(samples: [0.1]))
            next.reply?(PCM16k(samples: [0.3]))
            next.reply?(PCM16k(samples: [0.5]))
            await Task.yield()
            XCTAssertTrue(meter.isEmpty)
            XCTAssertEqual(all.count, 1)
            XCTAssertEqual(all.first?.deviceUID, "new")
            XCTAssertEqual(all.first?.pcm.samples, [0.3])
        }
    }

    func testCancelDisownsBlockedDriverWithoutWaiting() async throws {
        let factory = CaptureFakeFactory()
        let service = CaptureService(factory: factory)
        try service.start(deviceUID: "one") { _ in XCTFail("late meter") }
        factory.last?.held = true
        service.finish { _ in XCTFail("retired capture") }
        let reply = try XCTUnwrap(factory.last?.reply)
        service.cancel()
        XCTAssertNil(factory.last)
        reply(PCM16k(samples: [1]))
    }

    func testDeviceStopAndDriverLifetime() async throws {
        let factory = CaptureFakeFactory()
        let service = CaptureService(factory: factory)
        try service.start(deviceUID: "microphone", onLevel: { _ in })
        XCTAssertEqual(factory.last?.receivedUID, "microphone")
        weak var driver = factory.last
        var audio = service.stop()
        XCTAssertEqual(audio?.deviceUID, "microphone")
        XCTAssertEqual(audio?.pcm.samples, [0.25, -0.5])
        XCTAssertEqual(driver?.stopCount, 1)
        XCTAssertNil(service.stop())
        service.cancel()
        XCTAssertNotNil(driver)
        audio = nil
        XCTAssertNil(driver)
    }

    func testStartFailureAndRetry() async throws {
        let factory = CaptureFakeFactory()
        let failed = CaptureFakeDriver()
        failed.shouldFail = true
        factory.next = failed
        let service = CaptureService(factory: factory)
        XCTAssertThrowsError(try service.start(deviceUID: "bad", onLevel: { _ in }))
        XCTAssertNil(service.stop())
        try service.start(deviceUID: "good", onLevel: { _ in })
        XCTAssertEqual(factory.last?.receivedUID, "good")
        XCTAssertThrowsError(try service.start(deviceUID: "other", onLevel: { _ in }))
        service.cancel()
    }

    func testCancelIsIdempotent() async throws {
        let factory = CaptureFakeFactory()
        let driver = CaptureFakeDriver()
        factory.next = driver
        let service = CaptureService(factory: factory)
        try service.start(deviceUID: "", onLevel: { _ in })
        service.cancel()
        service.cancel()
        XCTAssertNil(service.stop())
        XCTAssertEqual(driver.stopCount, 1)
    }

    func testLevelsAndLateLevels() async throws {
        let scheduler = ManualScheduler()
        let factory = CaptureFakeFactory()
        let driver = CaptureFakeDriver()
        factory.next = driver
        let service = CaptureService(factory: factory)
        let delivered = expectation(description: "level delivered")
        var levels: [Float] = []
        try service.start(deviceUID: "first") { level in
            levels.append(level)
            delivered.fulfill()
        }
        _ = scheduler.schedule(after: 1) { driver.level?(0.5) }
        scheduler.advance(by: 1)
        await fulfillment(of: [delivered], timeout: 1)
        XCTAssertEqual(levels, [0.5])
        driver.level?(0.75)
        _ = service.stop()
        try service.start(deviceUID: "second", onLevel: { _ in })
        await Task.yield()
        XCTAssertEqual(levels, [0.5])
        service.cancel()
    }
}

extension CaptureServiceTests {
    func testBlockedAndRepeatedCallbacksReleaseTheReceiver() throws {
        final class Receiver { var audio: CapturedAudio? }
        for cancel in [true, false] {
            let factory = CaptureFakeFactory()
            let service = CaptureService(factory: factory)
            try service.start(deviceUID: "test") { _ in }
            factory.last?.held = true
            weak var driver = factory.last
            weak var owner: Receiver?
            var late: (@MainActor @Sendable (PCM16k) -> Void)?
            do {
                let receiver = Receiver()
                owner = receiver
                service.finish { receiver.audio = $0 }
                late = try XCTUnwrap(factory.last?.reply)
                if cancel {
                    service.cancel()
                } else {
                    late?(PCM16k(samples: [0.3]))
                    XCTAssertNotNil(receiver.audio)
                }
            }
            // The driver may retain or repeat its callback indefinitely.
            // Neither the receiver nor the delivered PCM may be held by it.
            XCTAssertNil(owner)
            XCTAssertNil(driver)
            late?(PCM16k(samples: [0.7]))
        }
    }
}

extension CaptureServiceTests {
    func testClockEvidenceBelongsOnlyToTheSealedTakeAndDoesNotChangeSamples() throws {
        let factory = CaptureFakeFactory()
        let service = CaptureService(factory: factory)
        for gap in [InputClock.Interval.atLeast10ms, .atLeast100ms, .atLeast1s, .none] {
            let device = CaptureFakeDriver()
            factory.next = device
            try service.start(deviceUID: "test", onLevel: { _ in })
            device.timingGap = gap
            let result = try XCTUnwrap(service.stop())
            device.timingGap = .none
            XCTAssertEqual(result.timingGap, gap)
            XCTAssertFalse(result.interrupted)
            XCTAssertEqual(result.pcm.samples, [0.25, -0.5])
            XCTAssertNil(service.stop())
        }
    }
}
