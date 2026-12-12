import Foundation
import XCTest
@testable import LightTTS

/// No test registers, unregisters, or queries an actual login item.
@MainActor final class LoginSettingTests: XCTestCase {
    private var writes: [Bool?] = []
    private var reply: CheckedContinuation<LoginSetting.Status, Never>?
    private var errors: [String] = []

    private func query(_ change: Bool?) async -> LoginSetting.Status {
        XCTAssertNil(reply)
        writes.append(change)
        return await withCheckedContinuation { reply = $0 }
    }

    private func send(_ enabled: Bool, error: String? = nil) {
        let result = reply
        reply = nil
        result?.resume(returning: LoginSetting.Status(enabled: enabled, error: error))
    }

    private func until(_ done: () -> Bool) async throws {
        let end = ProcessInfo.processInfo.systemUptime + 2
        while !done() {
            guard ProcessInfo.processInfo.systemUptime < end else { throw CancellationError() }
            try await Task.sleep(nanoseconds: 1_000_000)
        }
    }

    func testConfirmedValueOutlivesRefreshOverlappingAChange() async throws {
        let item = LoginSetting(query: query) { self.errors.append($0) }
        defer { send(false) }
        item.refresh()
        item.set(true)
        try await until { self.reply != nil }
        XCTAssertNil(item.enabled)
        XCTAssertFalse(item.changing)
        send(false)
        try await until { item.enabled == false }
        item.refresh()
        try await until { self.reply != nil }
        item.set(true)
        item.set(true)
        XCTAssertTrue(item.changing)
        send(false)
        try await until { self.reply != nil }
        XCTAssertEqual(writes, [nil, nil, true])
        XCTAssertEqual(item.enabled, false)
        send(true)
        try await until { !item.changing }
        XCTAssertEqual(item.enabled, true)
        XCTAssertEqual(errors, [])
    }

    func testFailedRequestReadsBackTheSystemValueAndActivationCoalesces() async throws {
        let item = LoginSetting(query: query) { self.errors.append($0) }
        defer { send(false) }
        item.refresh()
        try await until { self.reply != nil }
        send(true)
        try await until { item.enabled == true }
        item.set(false)
        try await until { self.reply != nil }
        for _ in 0..<100 { item.refresh() }
        send(true, error: "denied")
        try await until { self.reply != nil }
        XCTAssertFalse(item.changing)
        XCTAssertEqual(item.enabled, true)
        XCTAssertEqual(errors, ["denied"])
        XCTAssertEqual(writes, [nil, false, nil])
        send(false)
        try await until { item.enabled == false }
    }
}
