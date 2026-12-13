import CoreAudio
import LightTTSRuntime
import XCTest

@testable import LightTTS

final class AudioObservationTests: XCTestCase {
    private final class Ticket: @unchecked Sendable {
        let released: XCTestExpectation
        init(_ released: XCTestExpectation) { self.released = released }
        deinit { released.fulfill() }
        @inline(never) func received() { withExtendedLifetime(self) {} }
    }

    /// The system device list always exists. No permission, audio stream,
    /// default input, or physical microphone is needed to observe it.
    func testRebuildingInventoryDoesNotKeepItsSubscriberAlive() async {
        let released = expectation(description: "all inventory listeners retired")
        released.expectedFulfillmentCount = 24
        for _ in 0..<24 {
            let ticket = Ticket(released)
            let reader = InputInventoryReader { ticket.received() }
            let result = await reader.read()
            XCTAssertNotNil(result.inventory)
            withExtendedLifetime(reader) {}
        }
        await fulfillment(of: [released], timeout: 3)
    }
}
