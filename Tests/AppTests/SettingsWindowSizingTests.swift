import AppKit
import XCTest
@testable import LightTTS

final class SettingsWindowSizingTests: XCTestCase {
    func testResizeEnforcesEachMinimumDimension() {
        XCTAssertEqual(
            SettingsWindowSizing.clamped(NSSize(width: 400, height: 300)),
            NSSize(width: 750, height: 508))
        XCTAssertEqual(
            SettingsWindowSizing.clamped(NSSize(width: 1000, height: 300)),
            NSSize(width: 1000, height: 508))
        XCTAssertEqual(
            SettingsWindowSizing.clamped(NSSize(width: 400, height: 800)),
            NSSize(width: 750, height: 800))
        XCTAssertEqual(
            SettingsWindowSizing.clamped(NSSize(width: 1000, height: 800)),
            NSSize(width: 1000, height: 800))
    }
}

extension SettingsWindowSizingTests {
    func testReopenKeepsTheSavedDisplayEvenIfThePointerMoved() {
        let builtIn = NSRect(x: 0, y: 0, width: 1440, height: 900)
        let external = NSRect(x: -1920, y: 0, width: 1920, height: 1080)
        let saved = NSRect(x: -1750, y: 93, width: 987, height: 720)
        let reopened = SettingsWindowSizing.frame(
            reopening: saved, visible: [builtIn, external], preferred: builtIn)
        XCTAssertEqual(reopened, saved)
        let detached = SettingsWindowSizing.frame(
            reopening: saved, visible: [builtIn], preferred: builtIn)
        XCTAssertEqual(detached.size, saved.size)
        XCTAssertEqual(detached.midX, builtIn.midX)
        XCTAssertEqual(detached.midY, builtIn.midY)
    }

    func testWindowFromLargerDisplayIsClampedOnReopen() {
        let screen = NSRect(x: 20, y: 50, width: 1024, height: 720)
        let saved = NSRect(x: -2880, y: 0, width: 2600, height: 1520)
        XCTAssertEqual(
            SettingsWindowSizing.frame(
                reopening: saved, visible: [screen], preferred: screen), screen)
        XCTAssertEqual(
            SettingsWindowSizing.frame(
                reopening: nil, visible: [screen], preferred: screen
            ).size, SettingsWindowSizing.minimum)
    }
}
