import XCTest
@testable import LightTTS

final class PermissionStatusTests: XCTestCase {
    private final class Delayed: @unchecked Sendable {
        let started = DispatchSemaphore(value: 0)
        let release = DispatchSemaphore(value: 0)
        let second = DispatchSemaphore(value: 0)
        let finish = DispatchSemaphore(value: 0)
        private let lock = NSLock()
        private var calls: [String] = []
        var checked: [String] { lock.withLock { calls } }

        func check(_ player: String) -> PlayerPermission {
            lock.withLock { calls.append(player) }
            if player == "old" {
                started.signal()
                _ = release.wait(timeout: .now() + 3)
                return .allowed
            }
            second.signal()
            _ = finish.wait(timeout: .now() + 3)
            return .denied
        }
    }

    @MainActor func testNewerPlayerAndDismissalRevokeOlderChecks() async throws {
        let race = Delayed()
        let probe = PlayerPermissionProbe(players: ["old", "latest", "ignored"]) { race.check($0) }
        let status = PermissionStatus(probe: probe)
        status.refresh([("player", "old")])
        try await waitFor(race.started)
        for _ in 0..<1000 { status.refresh([("other", "ignored")]) }
        status.refresh([("new", "latest")])
        race.release.signal()
        try await waitFor(race.second)
        XCTAssertEqual(status.automation, [.init(name: "new", status: "Checking…")])
        status.refresh([])
        race.finish.signal()
        for _ in 0..<50 { try await Task.sleep(nanoseconds: 2_000_000) }
        XCTAssertEqual(status.automation, [])
        XCTAssertEqual(race.checked, ["old", "latest"])
        status.refresh([("new", "latest")])
        race.finish.signal()
        for _ in 0..<200 where status.automation.first?.status != "Not allowed" {
            try await Task.sleep(nanoseconds: 5_000_000)
        }
        XCTAssertEqual(status.automation, [.init(name: "new", status: "Not allowed")])
    }

    @MainActor private func waitFor(_ event: DispatchSemaphore) async throws {
        for _ in 0..<200 {
            if event.wait(timeout: .now()) == .success { return }
            try await Task.sleep(nanoseconds: 2_000_000)
        }
        XCTFail("preflight never started")
    }
}
