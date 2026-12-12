import Foundation
import LightTTSRuntime
import XCTest

final class MeterMotionTests: XCTestCase {
    func testRenderingStaysWithinAPixelFractionAndTracksQuietChanges() {
        for island in [false, true] {
            for scale: CGFloat in [1, 1.5, 2, 3] {
                var exact: CGFloat = 0
                var meter = MeterMotion()
                var draws = 0
                for i in 0..<20000 {
                    let burst = i % 250
                    let value: Float
                    switch burst {
                    case 0: value = 1
                    case 1...40: value = 0
                    case 41...140: value = Float(burst - 40) / 2000
                    default: value = Float((i * 711) % 350) / 300
                    }
                    let sample = CGFloat(min(1, max(0, value)))
                    if sample != exact {
                        exact = sample > exact ? sample : exact * 0.6 + sample * 0.4
                    }
                    let was = meter.drawn
                    let changed = meter.update(value, scale: scale, island: island)
                    if changed { draws += 1 } else { XCTAssertEqual(meter.drawn, was) }
                    let distance = abs(exact - meter.drawn)
                    XCTAssertLessThan(distance * scale * 7, 1.0 / 16)
                    if island { XCTAssertLessThan(distance * 1.35, 1.0 / 255) }
                    if sample == 1 { XCTAssertEqual(meter.drawn, 1) }
                    if burst == 40 { XCTAssertEqual(meter.drawn, 0) }
                    if burst == 140 { XCTAssertGreaterThan(meter.drawn, 0.04) }
                }
                XCTAssertLessThan(draws, 16000)
            }
        }
    }

    func testFirstFrameAndExactRestAfterSilence() {
        var meter = MeterMotion()
        XCTAssertTrue(meter.update(0, scale: 2, island: false))
        XCTAssertFalse(meter.update(0, scale: 2, island: false))
        XCTAssertTrue(meter.update(0.83, scale: 2, island: false))
        for _ in 0..<20 { _ = meter.update(0, scale: 2, island: false) }
        XCTAssertEqual(meter.drawn, 0)
        for _ in 0..<1000 { XCTAssertFalse(meter.update(0, scale: 2, island: false)) }
        XCTAssertTrue(meter.update(0.1, scale: 2, island: false))
    }
}
