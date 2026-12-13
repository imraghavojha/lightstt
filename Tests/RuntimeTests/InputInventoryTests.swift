import XCTest
@testable import LightTTSRuntime

final class InputInventoryTests: XCTestCase {
    typealias Device = InputDeviceDescriptor

    func testPinDefaultAndLiveLabelsTrackVerifiedIdentity() {
        let a = Device(id: "internal", name: "USB")
        let b = Device(id: "headset", name: "USB")
        let extra = Device(id: "third", name: "USB (1)")
        let pin = RouteIdentity(selection: a.id, device: 42, uid: a.id)!
        let following = RouteIdentity(selection: "", device: 19, uid: b.id)!
        for order in [[a, b, extra], [extra, b, a], [b, extra, a, b]] {
            for chosen in [a, b, extra] {
                let view = InputInventory(available: order, systemDefault: chosen)
                XCTAssertEqual(view.defaultAlias, Diagnostics.Alias(chosen.id))
                XCTAssertEqual(view.defaultAlias == pin.traceAlias, chosen == a)
                XCTAssertEqual(view.defaultAlias == following.traceAlias, chosen == b)
                let options = view.choices(for: a.id)
                XCTAssertEqual(options.map(\.id).first, "")
                XCTAssertEqual(options[1].id, chosen.id)
                XCTAssertEqual(Set(options.map(\.id)), ["", a.id, b.id, extra.id])
                XCTAssertEqual(Set(options.map(\.name)).count, 4)
                let current = pin.description(in: view, fallback: "USB")
                XCTAssertEqual(current, "USB (3)")
                XCTAssertEqual(following.description(in: view, fallback: "USB"), "USB (2)")
                XCTAssertEqual(
                    options.first { $0.id == a.id }?.name, (chosen == a ? "Pin " : "") + current)
                XCTAssertEqual(
                    options[0].name, "System Default · " + String(options[1].name.dropFirst(4)))
            }
        }
    }

    func testMissingPinnedInputStaysUnavailableAndComesBack() {
        let a = Device(id: "internal", name: "Internal")
        let b = Device(id: "headset", name: "Headset")
        let inventory = InputInventory(available: [a], systemDefault: a)
        XCTAssertEqual(
            inventory.choices(for: b.id).last, Device(id: b.id, name: "Unavailable microphone"))
        XCTAssertEqual(inventory.choices(for: "").map(\.id), ["", a.id])
        let arriving = InputInventory(available: [a], systemDefault: b)
        XCTAssertEqual(arriving.choices(for: b.id)[1], Device(id: b.id, name: "Pin Headset"))
        let empty = InputInventory(available: [], systemDefault: nil)
        XCTAssertNil(empty.defaultAlias)
        XCTAssertEqual(empty.choices(for: b.id).map(\.id), ["", b.id])
    }

    func testNoDeviceNameCanMasqueradeAsAnAction() {
        var seed: UInt64 = 9153
        func pick(_ n: Int) -> Int {
            seed = seed &* 6364136223846793005 &+ 1
            return Int(seed >> 32) % n
        }
        let words = [
            "USB", "USB (1)", "USB (2)", "Pin USB", "Pin USB (1)", "System Default · USB",
            "System Default", "Unavailable microphone", "Microphone", "", "Microphone (1)", "内蔵",
            "🎙", "USB",
        ]
        for _ in 0..<2048 {
            let devices = (0..<(1 + pick(17))).map {
                Device(id: "test-\($0)", name: words[pick(words.count)])
            }
            let active = devices[pick(devices.count)]
            let labels = InputInventory(available: devices, systemDefault: active).choices(
                for: "test-missing")
            XCTAssertEqual(labels.count, devices.count + 2)
            XCTAssertEqual(Set(labels.map(\.name)).count, labels.count)
            XCTAssertTrue(labels.allSatisfy { !$0.name.contains("test-") && !$0.name.isEmpty })
            let shuffled = InputInventory(available: devices.reversed(), systemDefault: active)
                .choices(for: "test-missing")
            XCTAssertEqual(labels.sorted { $0.id < $1.id }, shuffled.sorted { $0.id < $1.id })
        }
    }
}
