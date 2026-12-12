import AppKit
import XCTest

@testable import LightTTS

/// The global input monitor must stay installed for every shortcut that needs it.
@MainActor final class HotkeyMonitorEventsTests: XCTestCase {
    private let optionSpace = Shortcut(code: 49, flags: .option)
    private let escape = Shortcut(code: 53, flags: [])
    private let rightOption = Shortcut(code: 61, flags: [])

    private func events(_ shortcuts: [UInt32: Shortcut], mouse: Int = -1) -> NSEvent.EventTypeMask {
        let monitor = HotkeyMonitor()
        monitor.configuredShortcuts = shortcuts
        monitor.configuredMouseButton = mouse
        return monitor.monitoredEvents
    }

    func testKeyCombinationsNeedNoGlobalMonitor() {
        XCTAssertEqual(events([1: optionSpace, 3: escape]), [])
        let push = Shortcut(code: 49, flags: [.option, .shift])
        XCTAssertEqual(events([1: optionSpace, 2: push, 3: escape]), [])
    }

    func testModifierOnlyToggleWatchesFlagsAndKeys() {
        XCTAssertEqual(events([1: rightOption, 3: escape]), [.flagsChanged, .keyDown])
    }

    func testModifierOnlyPushToTalkWatchesFlags() {
        XCTAssertEqual(events([1: optionSpace, 2: rightOption, 3: escape]), [.flagsChanged])
    }

    func testModifierOnlyCancelWatchesFlags() {
        XCTAssertEqual(events([1: optionSpace, 3: Shortcut(code: 59, flags: [])]), [.flagsChanged])
    }

    func testMouseShortcutWatchesOtherMouseButtons() {
        XCTAssertEqual(
            events([1: optionSpace, 3: escape], mouse: 3), [.otherMouseDown, .otherMouseUp])
    }
}

extension HotkeyMonitorEventsTests {
    func testSwitchingAppsPreservesHeldKeysAndReleasesOnlyLostContacts() {
        let monitor = HotkeyMonitor()
        monitor.captureSuspended = { false }
        var push: [Bool] = []
        var mouse: [Bool] = []
        var toggles = 0
        monitor.onPush = { push.append($0) }
        monitor.onMouse = { mouse.append($0) }
        monitor.onShortcut = { _ in toggles += 1 }
        monitor.dispatch(1, true)
        monitor.dispatch(2, true)
        monitor.dispatch(4, true)
        monitor.reconcile { _ in true }
        monitor.dispatch(1, true)
        XCTAssertEqual(toggles, 1)
        XCTAssertEqual(push, [true])
        XCTAssertEqual(mouse, [true])
        monitor.reconcile { $0 == 2 }
        monitor.dispatch(1, true)
        XCTAssertEqual(toggles, 2)
        XCTAssertEqual(push, [true])
        XCTAssertEqual(mouse, [true, false])
        monitor.reconcile { _ in false }
        monitor.dispatch(2, false)
        XCTAssertEqual(push, [true, false])
    }

    func testRestartsMouseShortcutAfterCancellationAndLostMouseUp() {
        let monitor = HotkeyMonitor()
        monitor.captureSuspended = { false }
        var events: [Bool] = []
        monitor.onMouse = { events.append($0) }
        monitor.dispatch(4, true)
        monitor.setRecording(true)
        monitor.dispatch(4, true)
        monitor.setRecording(false)
        monitor.dispatch(4, true)
        monitor.dispatch(4, false)
        XCTAssertEqual(events, [true, true, false])
    }
}

extension HotkeyMonitorEventsTests {
    func testInvalidStoredShortcutsNeverTrapOrRegisterADifferentKey() {
        let code = "test.invalid.shortcut.Code"
        let mask = "test.invalid.shortcut.Flags"
        let store = SettingsDefaults.store
        defer {
            store.removeObject(forKey: code)
            store.removeObject(forKey: mask)
        }
        for (key, raw) in [(-1, 0), (Int.max, 0), (64, -1)] {
            store.set(key, forKey: code)
            store.set(raw, forKey: mask)
            XCTAssertEqual(Shortcut.load(code, mask, 49, .option).code, -1)
        }
        store.set(49, forKey: code)
        store.set(Int(NSEvent.ModifierFlags.option.rawValue), forKey: mask)
        XCTAssertEqual(Shortcut.load(code, mask, 49, .option).code, 49)
    }
}
