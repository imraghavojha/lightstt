import Foundation
#if canImport(Darwin)
    import Darwin
#else
    import Glibc
#endif

/// Own a freshly spawned child until it is reaped. The launcher must transfer
/// exclusive wait/signal ownership (never pass a Foundation Process PID).
/// Neither a successful signal nor an exit notification is a completed wait.
public final class HelperProcess: @unchecked Sendable {
    private let lock = NSLock()
    private let pid: pid_t
    private let done = DispatchGroup()
    private var running = true
    private var stopping = false
    private var success = false

    public init(
        spawn: () throws -> pid_t, lifetime: DispatchGroup? = nil,
        onUnexpectedExit: @escaping @Sendable () -> Void = {}
    ) throws {
        pid = try spawn()
        guard pid > 0 else { throw POSIXError(.ECHILD) }
        lifetime?.enter()
        done.enter()
        DispatchQueue.global(qos: .utility).async { [self] in
            // Don't occupy a Swift cooperative executor. WNOWAIT keeps the
            // process number reserved until we own the lock for the final wait.
            var info = siginfo_t()
            var result: Int32
            repeat {
                result = waitid(P_PID, id_t(pid), &info, WEXITED | WNOWAIT)
            } while result < 0 && errno == EINTR
            let requested = lock.withLock {
                if result == 0 {
                    var status: Int32 = 0
                    var waited: pid_t
                    repeat { waited = waitpid(pid, &status, 0) } while waited < 0 && errno == EINTR
                    success = waited == pid && status == 0
                }
                running = false
                return stopping
            }
            done.leave()
            lifetime?.leave()
            if !requested { onUnexpectedExit() }
        }
    }

    public var isRunning: Bool { lock.withLock { running } }
    public var stopRequested: Bool { lock.withLock { stopping } }

    /// Graceful shutdown first. The deadline only applies to a cancelled
    /// operation, never to a large model download that is still in progress.
    @discardableResult
    public func terminate() -> Bool {
        let requested = lock.withLock {
            guard !stopping else { return false }
            stopping = true
            if running {
                _ = kill(pid, SIGTERM)
                DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 1) {
                    [weak self] in
                    self?.forceIfNeeded()
                }
            }
            return true
        }
        return requested
    }
    private func forceIfNeeded() {
        lock.withLock { if running { _ = kill(pid, SIGKILL) } }
    }

    public func wait() async -> Bool {
        await withCheckedContinuation { reply in
            done.notify(queue: .global(qos: .utility)) { [self] in
                reply.resume(returning: lock.withLock { success })
            }
        }
    }
}
