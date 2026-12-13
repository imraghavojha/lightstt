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
    public enum Role: Sendable { case engine, download }
    public enum Event: Sendable {
        case spawned, stopping, forceRequested
        case reaped(status: Int32?, requested: Bool)
    }
    public typealias Observer = @Sendable (HelperProcess, Event) -> Void

    private final class Observers: @unchecked Sendable {
        let lock = NSLock()
        var callback: Observer?
    }
    private static let observers = Observers()

    public static func observe(_ listener: Observer?) {
        observers.lock.withLock { observers.callback = listener }
    }

    private func report(_ event: Event) {
        let box = Self.observers
        box.lock.withLock { box.callback }?(self, event)
    }

    /// A resource read must never race a reap and read an unrelated process
    /// that has since inherited the PID. Only the short system call runs here.
    public func sample<T>(_ read: (pid_t) -> T?) -> T? {
        lock.withLock { running ? read(pid) : nil }
    }

    public let role: Role
    private let lock = NSLock()
    private let pid: pid_t
    private let done = DispatchGroup()
    private var running = true
    private var stopping = false
    private var success = false

    #if canImport(Darwin)
        public typealias SpawnAttributes = posix_spawnattr_t?
    #else
        public typealias SpawnAttributes = posix_spawnattr_t
    #endif

    /// A launcher may be on a thread with blocked signals, and an ignored
    /// disposition survives exec. Give either kind of child a clean mask
    /// and a working termination signal. Do not change the parent process.
    public static func configure(_ attributes: inout SpawnAttributes) throws {
        func check(_ status: Int32) throws {
            guard status == 0 else { throw POSIXError(POSIXErrorCode(rawValue: status) ?? .EIO) }
        }
        var signals = sigset_t()
        sigemptyset(&signals)
        try check(posix_spawnattr_setsigmask(&attributes, &signals))
        sigaddset(&signals, SIGTERM)
        try check(posix_spawnattr_setsigdefault(&attributes, &signals))
        var flags = Int16(POSIX_SPAWN_SETSIGDEF) | Int16(POSIX_SPAWN_SETSIGMASK)
        #if canImport(Darwin)
            flags |= Int16(POSIX_SPAWN_CLOEXEC_DEFAULT)
        #endif
        try check(posix_spawnattr_setflags(&attributes, flags))
    }

    public init(
        role: Role = .engine, spawn: () throws -> pid_t, lifetime: DispatchGroup? = nil,
        onUnexpectedExit: @escaping @Sendable () -> Void = {}
    ) throws {
        self.role = role
        pid = try spawn()
        guard pid > 0 else { throw POSIXError(.ECHILD) }
        lifetime?.enter()
        done.enter()
        report(.spawned)
        DispatchQueue.global(qos: .utility).async { [self] in
            // Don't occupy a Swift cooperative executor. WNOWAIT keeps the
            // process number reserved until we own the lock for the final wait.
            var info = siginfo_t()
            var result: Int32
            repeat {
                result = waitid(P_PID, id_t(pid), &info, WEXITED | WNOWAIT)
            } while result < 0 && errno == EINTR
            var exitStatus: Int32?
            let requested = lock.withLock {
                if result == 0 {
                    var status: Int32 = 0
                    var waited: pid_t
                    repeat { waited = waitpid(pid, &status, 0) } while waited < 0 && errno == EINTR
                    success = waited == pid && status == 0
                    if waited == pid { exitStatus = status }
                }
                running = false
                return stopping
            }
            report(.reaped(status: exitStatus, requested: requested))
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
        if requested { report(.stopping) }
        return requested
    }
    private func forceIfNeeded() {
        let forced = lock.withLock {
            guard running else { return false }
            _ = kill(pid, SIGKILL)
            return true
        }
        if forced { report(.forceRequested) }
    }

    public func wait() async -> Bool {
        await withCheckedContinuation { reply in
            done.notify(queue: .global(qos: .utility)) { [self] in
                reply.resume(returning: lock.withLock { success })
            }
        }
    }
}
