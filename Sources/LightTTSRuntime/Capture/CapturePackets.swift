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
    // A failed close does not hold the writer permit. Leave the producer
    // a one-way notification it can consume without waiting on a lock.
    private let timeoutNotice = DispatchSemaphore(value: 0)
    private var head = 0  // producer only
    private var tail = 0  // consumer only
    private var stopped = false
    public enum Completion { case complete, overflow, failed, timedOut }
    private var result = Completion.complete
    private var partial = false

    public init(slots: [Packet]) {
        precondition(!slots.isEmpty && Set(slots.map(ObjectIdentifier.init)).count == slots.count)
        storage = slots
        empty = DispatchSemaphore(value: slots.count)
    }

    /// Only called by the single producer. A closed gate means Stop is in
    /// progress. A full queue is a recording fault, never a successful take.
    public func write(_ fill: (Packet) -> Bool) -> Write {
        append { fill($0) ? .publish : .failed }
    }

    public enum Fill { case buffered, publish, failed }

    /// Append to the producer's current slot. A seal publishes the last
    /// partial slot even if no further hardware callback arrives.
    public func append(_ fill: (Packet) -> Fill) -> Write {
        guard writer.wait(timeout: .now()) == .success else { return .closed }
        defer { writer.signal() }
        guard !quarantineIfNeeded(), !stopped else { return .closed }
        guard partial || empty.wait(timeout: .now()) == .success else { return fail(.overflow) }
        let outcome = fill(storage[head])
        guard !quarantineIfNeeded(ownsSlot: true) else { return .closed }
        switch outcome {
        case .buffered: partial = true
        case .publish: publish()
        case .failed:
            // The fill must advance its frame count only after a complete
            // render. Preserve any earlier, verified frames in this slot.
            if partial { publish() } else { empty.signal() }
            return fail(.failed)
        }
        return .accepted
    }

    // Only the writer permit's owner touches partial or result. Once a
    // callback has outlived Stop, its entire mutable slot is suspect. Leave
    // all earlier published slots intact for interrupted-take recovery.
    private func quarantineIfNeeded(ownsSlot: Bool = false) -> Bool {
        guard timeoutNotice.wait(timeout: .now()) == .success else { return false }
        if ownsSlot || partial { empty.signal() }
        partial = false
        result = .timedOut
        stopped = true
        return true
    }

    private func publish() {
        partial = false
        head = (head + 1) % storage.count
        ready.signal()
    }

    private func fail(_ reason: Completion) -> Write {
        stopped = true
        result = reason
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
        close(timeout: timeout) == .complete
    }

    public func close(timeout: DispatchTime = .now() + .milliseconds(3)) -> Completion {
        guard writer.wait(timeout: timeout) == .success else {
            timeoutNotice.signal()
            return .timedOut
        }
        defer { writer.signal() }
        if quarantineIfNeeded() { return .timedOut }
        stopped = true
        if partial { publish() }
        return result
    }

    deinit {
        // libdispatch requires the semaphore's original permits to be returned.
        if partial { publish() }
        drain { _ in }
    }
}
