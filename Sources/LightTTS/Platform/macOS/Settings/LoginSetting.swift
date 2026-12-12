import Combine
import Foundation
import ServiceManagement

/// Serialize changes and read back the system's answer. Keep the last
/// confirmed value (including across Settings windows) while refreshing.
@MainActor final class LoginSetting: ObservableObject {
    struct Status: Sendable {
        let enabled: Bool
        var error: String?
    }

    @Published private(set) var enabled: Bool?
    @Published private var requested: Bool?
    var changing: Bool { requested != nil }
    private var reading = false
    private var refreshAgain = false
    private let query: (Bool?) async -> Status
    private let report: (String) -> Void

    init(
        query: @escaping (Bool?) async -> Status = LoginSetting.system,
        report: @escaping (String) -> Void
    ) {
        self.query = query
        self.report = report
    }

    nonisolated static func system(_ change: Bool?) async -> Status {
        // SMAppService.status is synchronous IPC. It can take longer than
        // one display interval, even if the setting hasn't changed.
        await Task.detached(priority: .userInitiated) { perform(change) }.value
    }

    nonisolated private static func perform(_ change: Bool?) -> Status {
        let service = SMAppService.mainApp
        var failure: String?
        do {
            if let change {
                if change { try service.register() } else { try service.unregister() }
            }
        } catch { failure = error.localizedDescription }
        return Status(enabled: service.status == .enabled, error: failure)
    }

    func refresh() {
        guard !reading, !changing else {
            refreshAgain = true
            return
        }
        request(nil)
    }

    func set(_ value: Bool) {
        guard let enabled, enabled != value, !changing else { return }
        requested = value
        // A read may already be running when the user clicks. Wait for it
        // before issuing the write so it can't overwrite the write's reply.
        if !reading { request(value) }
    }

    private func request(_ value: Bool?) {
        reading = true
        Task {
            let status = await query(value)
            if value == nil, let requested {
                request(requested)
                return
            }
            reading = false
            if enabled != status.enabled { enabled = status.enabled }
            if changing { requested = nil }
            if let error = status.error { report(error) }
            if refreshAgain {
                refreshAgain = false
                refresh()
            }
        }
    }
}
