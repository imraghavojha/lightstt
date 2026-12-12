import Foundation
import LightTTSRuntime
import XCTest

final class CapturePacketsTests: XCTestCase {
    final class Packet { var sample = 0 }
    func testClockGapsAndMissingTimestampsAreNotQueueOverruns() {
        var clock = InputClock()
        clock.observe(0, frames: 512)
        clock.observe(512.001, frames: 512)
        clock.observe(nil, frames: 300)
        clock.observe(8_000, frames: 512)
        clock.observe(.nan, frames: 512)
        clock.observe(1, frames: 512)
        XCTAssertFalse(clock.advanced)
        XCTAssertFalse(clock.reversed)
        clock.observe(514, frames: 512)
        XCTAssertTrue(clock.advanced)
        clock.observe(0, frames: 512)
        XCTAssertTrue(clock.reversed)
        let ring = CapturePackets(slots: [Packet()])
        XCTAssertEqual(ring.close(), .complete)
    }

    func testSealPublishesOnlyCompletedFramesFromAnUnfinishedBatch() {
        for failure in [false, true] {
            let queue = CapturePackets(slots: [Packet(), Packet()])
            for i in 0..<100 {
                XCTAssertEqual(
                    queue.append {
                        $0.sample = i
                        return .buffered
                    }, .accepted)
                queue.drain { _ in XCTFail("unsealed data") }
            }
            if failure {
                XCTAssertEqual(queue.append { _ in .failed }, .failed)
            }
            XCTAssertEqual(queue.seal(), !failure)
            var items = [Int]()
            queue.drain { items.append($0.sample) }
            XCTAssertEqual(items, [99])
            XCTAssertEqual(queue.append { _ in .publish }, .closed)
            queue.drain { _ in XCTFail("double delivery") }
        }
    }

    func testBatchWrapDoesNotDuplicateOrDropTheLastSlot() {
        let queue = CapturePackets(slots: [Packet(), Packet(), Packet()])
        var received = [Int]()
        for i in 0..<10001 {
            XCTAssertEqual(
                queue.append {
                    $0.sample = i
                    return i.isMultiple(of: 3) ? .publish : .buffered
                }, .accepted)
            if i.isMultiple(of: 7) { queue.drain { received.append($0.sample) } }
        }
        XCTAssertTrue(queue.seal())
        queue.drain { received.append($0.sample) }
        XCTAssertEqual(received, Array(stride(from: 0, through: 9999, by: 3)) + [10000])
        let partial = CapturePackets(slots: [Packet()])
        XCTAssertEqual(partial.append { _ in .buffered }, .accepted)
    }

    func testNoOverwriteAndFailureIsSticky() {
        let queue = CapturePackets(slots: [Packet(), Packet()])
        XCTAssertEqual(
            queue.write {
                $0.sample = 1
                return true
            }, .accepted)
        XCTAssertEqual(
            queue.write {
                $0.sample = 2
                return true
            }, .accepted)
        XCTAssertEqual(
            queue.write {
                $0.sample = 3
                return true
            }, .failed)
        XCTAssertEqual(
            queue.write { _ in
                XCTFail("render after failure")
                return true
            }, .closed)
        XCTAssertFalse(queue.seal())
        XCTAssertEqual(queue.close(), .overflow)
        var read = [Int]()
        queue.drain { read.append($0.sample) }
        queue.drain { XCTFail("duplicate packet \($0.sample)") }
        XCTAssertEqual(read, [1, 2])
    }

    func testFailureInRenderNeverPublishesCorruptSamples() {
        let queue = CapturePackets(slots: [Packet(), Packet()])
        XCTAssertEqual(
            queue.write {
                $0.sample = 1
                return true
            }, .accepted)
        XCTAssertEqual(
            queue.write {
                $0.sample = 2
                return false
            }, .failed)
        XCTAssertFalse(queue.seal())
        XCTAssertEqual(queue.close(), .failed)
        var read = [Int]()
        queue.drain { read.append($0.sample) }
        XCTAssertEqual(read, [1])
    }

    func testStalledRenderCannotBlockStop() {
        let queue = CapturePackets(slots: [Packet()])
        let entered = DispatchSemaphore(value: 0)
        let resume = DispatchSemaphore(value: 0)
        let done = DispatchSemaphore(value: 0)
        DispatchQueue.global().async {
            _ = queue.write { _ in
                entered.signal()
                resume.wait()
                return true
            }
            done.signal()
        }
        XCTAssertEqual(entered.wait(timeout: .now() + 3), .success)
        XCTAssertFalse(queue.seal(timeout: .now()))
        XCTAssertEqual(queue.close(timeout: .now()), .timedOut)
        queue.drain { _ in XCTFail("in-flight data must not be exposed") }
        resume.signal()
        XCTAssertEqual(done.wait(timeout: .now() + 3), .success)
        queue.drain { _ in XCTFail("late callback was published") }
        XCTAssertEqual(
            queue.write { _ in
                XCTFail("render after timeout")
                return true
            }, .closed)
        XCTAssertEqual(queue.close(), .timedOut)
    }

    func testTimeoutQuarantinesOnlyInFlightSlotAcrossSubsequentCallbacks() {
        for completion in [CapturePackets<Packet>.Fill.failed, .buffered, .publish] {
            let queue = CapturePackets(slots: [Packet(), Packet(), Packet()])
            XCTAssertEqual(
                queue.write {
                    $0.sample = 42
                    return true
                }, .accepted)
            XCTAssertEqual(
                queue.append {
                    $0.sample = 100
                    return .buffered
                }, .accepted)
            XCTAssertEqual(
                queue.append {
                    XCTAssertEqual(queue.close(timeout: .now()), .timedOut)
                    $0.sample = 200
                    return completion
                }, .closed)
            XCTAssertEqual(
                queue.append { _ in
                    XCTFail("reopened gate")
                    return .publish
                }, .closed)
            XCTAssertEqual(queue.close(), .timedOut)
            var delivered = [Int]()
            queue.drain { delivered.append($0.sample) }
            XCTAssertEqual(delivered, [42])
        }
    }

    func testOrderedDeliveryAcrossThreadsAndWraps() {
        let queue = CapturePackets(slots: (0..<8).map { _ in Packet() })
        let sent = DispatchSemaphore(value: 0)
        let done = DispatchSemaphore(value: 0)
        let producer = DispatchGroup()
        producer.enter()
        DispatchQueue.global().async {
            defer { producer.leave() }
            for batch in 0..<1000 {
                for item in 0..<7 {
                    let result = queue.write {
                        $0.sample = 7 * batch + item
                        return true
                    }
                    XCTAssertEqual(result, .accepted)
                }
                sent.signal()
                guard done.wait(timeout: .now() + 3) == .success else { return }
            }
        }
        var read = [Int]()
        for _ in 0..<1000 {
            guard sent.wait(timeout: .now() + 3) == .success else {
                return XCTFail("producer stuck")
            }
            queue.drain { read.append($0.sample) }
            done.signal()
        }
        XCTAssertEqual(producer.wait(timeout: .now() + 3), .success)
        XCTAssertTrue(queue.seal())
        XCTAssertEqual(queue.write { _ in true }, .closed)
        XCTAssertEqual(read, Array(0..<7000))
    }
}

extension CapturePacketsTests {
    func testSampleClockAndHostTimeMustAgreeOnOneAdjacentInterval() {
        let epoch = UInt64.max - 100_000_000
        let rates = [8_000, 16_000, 44_100, 48_000, 96_000]
        for rate in rates {
            func jump(_ frames: Int, hostGap: Int?, invalid: Bool = false) -> InputClock {
                var clock = InputClock(sampleRate: Double(rate), hostFrequency: 24_000_000)
                let ticks = UInt64(
                    (Double(240 + (hostGap ?? 0)) * 24_000_000 / Double(rate)).rounded())
                clock.observe(0, frames: 240, host: epoch)
                if invalid { clock.observe(nil, frames: 240) }
                clock.observe(
                    Double(240 + frames), frames: 512, host: hostGap == nil ? nil : epoch + ticks)
                return clock
            }
            XCTAssertTrue(jump(rate, hostGap: 0).advanced)
            XCTAssertEqual(jump(rate, hostGap: 0).longest, .none)
            XCTAssertEqual(jump(rate, hostGap: nil).longest, .none)
            XCTAssertEqual(jump(rate, hostGap: rate, invalid: true).longest, .none)
            XCTAssertEqual(jump(4, hostGap: 4).longest, .none)
            XCTAssertEqual(jump(rate / 100, hostGap: rate / 100).longest, .atLeast10ms)
            XCTAssertEqual(jump(rate / 10, hostGap: rate / 10).longest, .atLeast100ms)
            var clock = jump(rate, hostGap: rate)
            XCTAssertEqual(clock.longest, .atLeast1s)
            clock.observe(5, frames: 240, host: 0)
            clock.observe(Double(245 + rate / 10), frames: 240, host: 2_500_000)
            XCTAssertTrue(clock.reversed)
            XCTAssertEqual(clock.longest, .atLeast1s)
        }
    }
}
