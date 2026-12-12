import Foundation
import LightTTSRuntime
import XCTest

final class CapturePacketsTests: XCTestCase {
    final class Packet { var sample = 0 }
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
        queue.drain { _ in XCTFail("in-flight data must not be exposed") }
        resume.signal()
        XCTAssertEqual(done.wait(timeout: .now() + 3), .success)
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
