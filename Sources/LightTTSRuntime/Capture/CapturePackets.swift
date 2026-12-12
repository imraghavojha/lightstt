import Foundation

/// Bounded handoff between a single Core Audio render thread and a serialized
/// consumer. A packet is owned by exactly one side. There is no storage growth,
/// blocking wait or conversion on the producer. Never overwrite unread audio.
public final class CapturePackets<Packet: AnyObject>: @unchecked Sendable {
    public enum Write: Equatable { case accepted, failed, closed }

    private let storage: [Packet]
    private let empty: DispatchSemaphore
    private let ready = DispatchSemaphore(value: 0)
    private let writer = DispatchSemaphore(value: 1)
    private var head = 0  // producer only
    private var tail = 0  // consumer only
    private var stopped = false
    private var broken = false

    public init(slots: [Packet]) {
        precondition(!slots.isEmpty && Set(slots.map(ObjectIdentifier.init)).count == slots.count)
        storage = slots
        empty = DispatchSemaphore(value: slots.count)
    }

    /// Only called by the single producer. A closed gate means Stop is in
    /// progress. A full queue is a recording fault, never a successful take.
    public func write(_ fill: (Packet) -> Bool) -> Write {
        guard writer.wait(timeout: .now()) == .success else { return .closed }
        defer { writer.signal() }
        guard !stopped else { return .closed }
        guard empty.wait(timeout: .now()) == .success else { return fail() }
        guard fill(storage[head]) else {
            empty.signal()
            return fail()
        }
        head = (head + 1) % storage.count
        ready.signal()
        return .accepted
    }

    private func fail() -> Write {
        stopped = true
        broken = true
        return .failed
    }

    /// Called by the serialized consumer and once more by Stop after sealing.
    public func drain(_ use: (Packet) -> Void) {
        for _ in storage.indices {
            guard ready.wait(timeout: .now()) == .success else { return }
            use(storage[tail])
            tail = (tail + 1) % storage.count
            empty.signal()
        }
    }

    /// Permit an in-flight render to finish. A wedged driver cannot keep
    /// the UI waiting, and a late callback cannot append to a submitted take.
    public func seal(timeout: DispatchTime = .now() + .milliseconds(3)) -> Bool {
        guard writer.wait(timeout: timeout) == .success else { return false }
        defer { writer.signal() }
        stopped = true
        return !broken
    }

    deinit {
        // libdispatch requires the semaphore's original permits to be returned.
        drain { _ in }
    }
}
