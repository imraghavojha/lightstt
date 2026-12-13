import Foundation
import LightTTSRuntime

/// The app owns one journal. Enqueue holds a short lock only to reserve a
/// bounded slot. The utility queue owns the files, encoder and resource reads.
final class TraceJournal: Diagnostics.Receiver, @unchecked Sendable {
    private struct Pending: Sendable {
        let wallMS: Int64
        let us: UInt64
        let take: UInt64
        let event: TraceName
        let value: UInt32?
        var count: UInt32 = 1
    }

    struct Status {
        var written: UInt64 = 0
        var failed: UInt64 = 0
        var dropped: UInt64 = 0
    }

    typealias Probe = @Sendable () -> ([TraceUsage], Int)
    private let archive: TraceArchive
    private var session = UInt64.random(in: 1..<(1 << 53))
    private let info = TraceBuild()
    private let origin = DispatchTime.now().uptimeNanoseconds
    private let probe: Probe
    private let queue = DispatchQueue(label: "com.lighttts.local-trace", qos: .utility)
    private let signal: DispatchSourceUserDataAdd
    private let timer: DispatchSourceTimer
    private let capacity: Int
    private let lock = NSLock()

    // Protected by lock. Never let a rotation, export or stalled filesystem
    // retain a growing list of tasks or hold up input.
    private var enabled = false
    private var pending = [Pending]()
    private var burst: (kind: TraceName.Burst, take: UInt64, start: UInt64)?
    private var latest: Pending?
    private var skipped: UInt32 = 0
    // Queue only.
    private var prepared = false
    private var seq: UInt64 = 0
    private var lost: UInt32 = 0
    private var status = Status()

    init(archive: TraceArchive, capacity: Int = 256, probe: @escaping Probe) {
        self.archive = archive
        self.capacity = capacity
        self.probe = probe
        signal = DispatchSource.makeUserDataAddSource(queue: queue)
        timer = DispatchSource.makeTimerSource(queue: queue)
        signal.setEventHandler { [weak self] in self?.drain() }
        timer.setEventHandler { [weak self] in self?.sampleIfEnabled() }
        signal.activate()
        timer.activate()
    }

    deinit {
        signal.cancel()
        timer.cancel()
    }

    func start() {
        // Timestamp the recovery boundary before new observations are admitted.
        let recovery = mark(.recoveredTail)
        let previous = mark(.previousExitUnknown)
        lock.withLock { enabled = true }
        queue.async { [self] in
            if !prepared {
                prepared = true
                do {
                    let (last, truncated) = try archive.recover()
                    if truncated { save(recovery) }
                    if let last, last.event != .step(.shutdown), last.event != .step(.traceStopped)
                    {
                        save(previous)
                    }
                } catch { failed() }
            }
            arm()
        }
    }

    private func offset(_ time: UInt64) -> UInt64 {
        time < origin ? 0 : (time - origin) / 1_000
    }

    private func mark(_ step: Diagnostics.Step, value: UInt32? = nil) -> Pending {
        Pending(
            wallMS: Int64(Date().timeIntervalSince1970 * 1000),
            us: offset(DispatchTime.now().uptimeNanoseconds), take: 0, event: .step(step),
            value: value)
    }

    private func arm() {
        // One reading per five minutes only in the opt-in build. No callback
        // per level, no wakeups from a stopped or absent journal.
        if lock.withLock({ enabled }) {
            timer.schedule(deadline: .now() + .seconds(300), leeway: .seconds(30))
        } else {
            timer.schedule(deadline: .distantFuture)
        }
    }

    private func sampleIfEnabled() {
        lock.withLock {
            guard enabled else { return }
            endBurst()
            reserve(mark(.processSample))
        }
        drain()
        arm()
    }

    // Preserve the initial sample observation immediately. Coalesce only
    // subsequent rapid signals. A boundary such as Stop always flushes them.
    func enqueue(_ observation: Diagnostics.Observation) {
        let name: TraceName
        if let step = observation.step {
            name = .step(step)
        } else if let event = observation.event {
            name = .event(event)
        } else {
            return
        }
        let item = Pending(
            wallMS: Int64(Date().timeIntervalSince1970 * 1000),
            us: offset(observation.time), take: observation.take, event: name,
            value: observation.value)
        let notify = lock.withLock {
            guard enabled else { return false }
            let empty = pending.isEmpty
            if let kind = name.burst {
                if let burst, burst.kind == kind, burst.take == item.take,
                    item.us < burst.start + 1_000_000
                {
                    var copy = item
                    copy.count = Self.plusOne(latest?.count ?? 0)
                    latest = copy
                    return false
                }
                endBurst()
                burst = (kind, item.take, item.us)
            } else {
                endBurst()
            }
            reserve(item)
            return empty
        }
        if notify { signal.add(data: 1) }
    }

    private static func plusOne(_ n: UInt32) -> UInt32 { n == .max ? n : n + 1 }

    private func reserve(_ item: Pending) {
        if pending.count < capacity {
            pending.append(item)
        } else {
            skipped = Self.plusOne(skipped)
        }
    }

    private func endBurst() {
        if let latest { reserve(latest) }
        latest = nil
        burst = nil
    }

    private func drain(all: Bool = false) {
        let (batch, omitted) = lock.withLock {
            if all { endBurst() }
            let batch = pending
            pending = []
            let dropped = skipped
            skipped = 0
            return (batch, dropped)
        }
        for row in batch { save(row) }
        if omitted > 0 {
            status.dropped += UInt64(omitted)
            save(mark(.lostEvents, value: omitted))
        }
    }

    private func failed() {
        status.failed += 1
        lost = Self.plusOne(lost)
    }

    private func save(_ item: Pending) {
        do {
            if lost > 0 {
                try persist(mark(.writeFailed, value: lost))
                lost = 0
            }
            try persist(item)
        } catch {
            failed()
        }
    }

    private func persist(_ item: Pending) throws {
        let reading: TraceReading?
        if item.event.resourceBoundary {
            let (processes, omitted) = probe()
            reading = TraceReading(
                sampledUS: offset(DispatchTime.now().uptimeNanoseconds),
                processes: processes, omitted: omitted)
        } else {
            reading = nil
        }
        seq += 1
        let row = TraceRecord(
            schema: 1, session: session, seq: seq, wallMS: item.wallMS,
            us: item.us, take: item.take, event: item.event, value: item.value, count: item.count,
            info: info, usage: reading)
        try archive.append(row)
        status.written += 1
    }

    /// Stop admission synchronously. Queue file work after accepted events.
    /// The bounded wait is only for process termination.
    @discardableResult func stop(wait: Bool = false) -> Bool {
        lock.withLock { enabled = false }
        let done = DispatchSemaphore(value: 0)
        queue.async { [self] in
            arm()
            drain(all: true)
            done.signal()
        }
        return !wait || done.wait(timeout: .now() + .seconds(1)) == .success
    }

    func inspect(_ completion: @escaping @Sendable (Status) -> Void) {
        queue.async { [self] in
            drain(all: true)
            completion(status)
        }
    }

    func export(
        to url: URL, completion: @escaping @Sendable (Result<TraceArchive.Export, Error>) -> Void
    ) {
        queue.async { [self] in
            drain(all: true)
            completion(Result { try archive.export(to: url) })
        }
    }

    func erase(completion: @escaping @Sendable (Bool) -> Void) {
        queue.async { [self] in
            guard !lock.withLock({ enabled }) else {
                completion(false)
                return
            }
            drain(all: true)
            do {
                try archive.erase()
                prepared = false
                status = Status()
                lost = 0
                seq = 0
                session = UInt64.random(in: 1..<(1 << 53))
                completion(true)
            } catch { completion(false) }
        }
    }
}
