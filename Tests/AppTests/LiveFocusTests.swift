import ApplicationServices
import XCTest

@testable import LightTTS

final class LiveFocusTests: XCTestCase {
    func testSystemFocusCannotBeOverriddenByCachedOrAppLocalState() {
        for reported: pid_t? in [42, 73, nil] {
            let result = FocusTarget.liveFocusMatches(
                expected: 42, status: .success, systemPID: reported
            ) {
                XCTFail("Do not override a system response")
                return true
            }
            XCTAssertEqual(result, reported == 42)
        }
    }

    func testUnavailableSystemFocusRequiresDirectWindowConfirmation() {
        for status: AXError in [.cannotComplete, .noValue] {
            for verified in [false, true] {
                XCTAssertEqual(
                    FocusTarget.liveFocusMatches(expected: 42, status: status, systemPID: nil) {
                        verified
                    }, verified)
            }
        }
        for status: AXError in [.apiDisabled, .invalidUIElement, .failure] {
            XCTAssertFalse(
                FocusTarget.liveFocusMatches(expected: 42, status: status, systemPID: nil) {
                    true
                })
        }
    }
}
