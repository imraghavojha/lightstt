import Foundation

private final class ProbeFixture: @unchecked Sendable {
    private let lock = NSLock()
    private var attempts = 0
    var count: Int { lock.withLock { attempts } }
    let unblock = DispatchSemaphore(value: 0)
    let started = DispatchSemaphore(value: 0)

    func read(_ name: String) -> PlayerPermission {
        if name == "other" { return .notRequested }
        let first = lock.withLock {
            attempts += 1
            return attempts == 1
        }
        if first {
            started.signal()
            precondition(unblock.wait(timeout: .now() + 5) == .success)
            return .allowed
        }
        return .denied
    }
}

func checkPermissionScenarios() {
    let fixture = ProbeFixture()
    let access = PlayerPermissionProbe(players: ["player", "other"]) { fixture.read($0) }
    precondition(access.check("missing") == .unavailable)
    precondition(access.check("player", until: .now() + .milliseconds(20)) == .unavailable)
    precondition(fixture.started.wait(timeout: .now() + 2) == .success)
    for _ in 0..<10000 {
        precondition(access.check("player", until: .now()) == .unavailable)
    }
    precondition(fixture.count == 1)
    precondition(access.check("other") == .notRequested)
    fixture.unblock.signal()
    precondition(access.check("player") == .denied)
    precondition(fixture.count == 2)
    print(
        "PASS stalled and late permission checks, isolated players and fresh denial after recovery")
}
