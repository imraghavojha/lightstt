import XCTest
@testable import LightTTSRuntime

final class ShortcutContactTests: XCTestCase {
    func testLostReleaseNeedsARealHoldAndTwoReadings() {
        var probe = ShortcutContact()
        var reads = 0
        func sample(_ time: Double, _ state: Bool?) -> Bool {
            probe.released(at: time) {
                reads += 1
                return state
            }
        }
        XCTAssertFalse(sample(10, false))
        XCTAssertEqual(reads, 0)
        probe.begin(at: 10)
        for t in 10..<20 { XCTAssertFalse(sample(Double(t), false)) }
        XCTAssertFalse(sample(20, true))
        XCTAssertFalse(sample(20.3, false))
        XCTAssertFalse(sample(20.4, false))
        XCTAssertFalse(sample(20.6, true))
        XCTAssertFalse(sample(21, false))
        XCTAssertFalse(sample(22, nil))
        XCTAssertFalse(sample(23, false))
        XCTAssertFalse(sample(24, false))
        XCTAssertFalse(sample(25, true))
        XCTAssertFalse(sample(25.25, false))
        XCTAssertTrue(sample(25.51, false))
        let done = reads
        XCTAssertFalse(sample(30, false))
        XCTAssertEqual(reads, done)
    }
    func testReleaseBeforeFirstBufferUsesTrustedPressExceptForTapMode() {
        var probe = ShortcutContact()
        probe.begin(at: 10, heldAtPress: true)
        XCTAssertFalse(probe.released(at: 11) { false })
        XCTAssertTrue(probe.released(at: 11.5) { false })
        probe.begin(at: 15, minimumHold: 0.3, heldAtPress: true)
        XCTAssertFalse(probe.released(at: 16) { false })
        XCTAssertFalse(probe.released(at: 16.5) { false })
    }
    func testCancellationTapAndRestartCannotBecomeLongHolds() {
        var probe = ShortcutContact()
        probe.begin(at: 1, minimumHold: 0.3)
        XCTAssertFalse(probe.released(at: 1.2) { true })
        XCTAssertFalse(probe.released(at: 1.4) { false })
        XCTAssertFalse(probe.released(at: 1.7) { false })
        probe.begin(at: 2, minimumHold: 0.3)
        XCTAssertFalse(probe.released(at: 2.4) { true })
        XCTAssertFalse(probe.released(at: 2.7) { false })
        probe.clear()
        XCTAssertFalse(probe.released(at: 3.0) { false })
        probe.begin(at: 4)
        XCTAssertFalse(probe.released(at: 4.3) { false })
        XCTAssertFalse(probe.released(at: 4.6) { false })
        XCTAssertFalse(probe.released(at: 4.9) { true })
        XCTAssertFalse(probe.released(at: 5.2) { false })
        XCTAssertTrue(probe.released(at: 5.5) { false })
    }
}
