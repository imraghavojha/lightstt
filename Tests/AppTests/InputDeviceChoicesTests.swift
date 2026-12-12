import XCTest

@testable import LightTTS

final class InputDeviceChoicesTests: XCTestCase {
    func testSystemDefaultAppearsOnceAsFollowDefaultChoice() {
        let builtIn = InputDevice(id: "BuiltInMicrophoneDevice", name: "MacBook Pro Microphone")
        let usb = InputDevice(id: "usb-1", name: "USB Mic")
        let choices = InputDevice.choices(available: [builtIn, usb], systemDefault: builtIn)
        XCTAssertEqual(choices.map(\.id), ["", "usb-1"])
        XCTAssertEqual(choices.map(\.name), ["MacBook Pro Microphone", "USB Mic"])
    }

    func testPinnedDefaultRemainsDistinctAfterDefaultChangesAndDisconnects() {
        let a = InputDevice(id: "a", name: "USB")
        let b = InputDevice(id: "b", name: "USB")
        for current in [a, b] {
            let options = InputDevice.options(
                available: [a, b], systemDefault: current, selected: a.id)
            XCTAssertEqual(Set(options.map(\.id)), ["", "a", "b"])
            XCTAssertEqual(options.filter { $0.id == a.id }.count, 1)
            XCTAssertTrue(options[0].name.contains("System Default"))
        }
        let missing = InputDevice.options(available: [b], systemDefault: b, selected: a.id)
        XCTAssertEqual(missing.last?.id, "a")
        XCTAssertTrue(missing.last!.name.contains("Unavailable"))
    }

    func testIdenticalDeviceNamesStayDistinctAcrossDiscoveryOrderAndDefaultChanges() {
        let a = InputDevice(id: "a", name: "USB")
        let b = InputDevice(id: "b", name: "USB")
        let c = InputDevice(id: "c", name: "USB")
        for current in [a, b] {
            for order in [[c, a, b], [a, b, c]] {
                let options = InputDevice.options(
                    available: order, systemDefault: current, selected: c.id)
                XCTAssertEqual(Set(options.map(\.name)).count, 4)
                XCTAssertEqual(options.first { $0.id == c.id }?.name, "USB (3)")
                XCTAssertEqual(options[1].id, current.id)
            }
        }
    }

    func testCoreAudioPrivateAggregatesAreHidden() {
        XCTAssertTrue(
            InputDevice.isHiddenSystemDevice(
                uid: "CADefaultDeviceAggregate-1234-5", name: "CADefaultDeviceAggregate-1234-5"))
        XCTAssertTrue(
            InputDevice.isHiddenSystemDevice(uid: "VPAUAggregateAudioDevice-0x1", name: "x"))
        XCTAssertFalse(
            InputDevice.isHiddenSystemDevice(
                uid: "BuiltInMicrophoneDevice", name: "MacBook Pro Microphone"))
    }
}
