import Foundation

/// Advance explicitly. Model a real run loop where invalidating a timer cannot retract
/// its callback once the callback has been queued to the main actor.
@MainActor
final class TestClock: InputScheduling {
    private final class Stamp: @unchecked Sendable {
        private let lock = NSLock()
        private var value = 0.0
        func read() -> Double { lock.withLock { value } }
        func write(_ now: Double) { lock.withLock { value = now } }
    }
    private let stamp = Stamp()
    var sampleTime: @Sendable () -> TimeInterval { { [stamp] in stamp.read() } }
    final class Ticket: ScheduledCancellation {
        var cancelled = false
        func cancel() { cancelled = true }
    }

    struct Job {
        let deadline: TimeInterval
        let ticket: Ticket
        let fire: @MainActor () -> Void
    }

    private(set) var monotonicTime = 0.0 { didSet { stamp.write(monotonicTime) } }
    private(set) var jobs: [Job] = []
    var wallOffset: TimeInterval = 0
    var wallTime: Date { Date(timeIntervalSince1970: monotonicTime + wallOffset) }

    func schedule(after delay: TimeInterval, _ action: @escaping @MainActor () -> Void)
        -> any ScheduledCancellation
    {
        let ticket = Ticket()
        jobs.append(Job(deadline: monotonicTime + max(0, delay), ticket: ticket, fire: action))
        return ticket
    }

    func advance(_ seconds: TimeInterval, includeCancelled: Bool = false) {
        let end = monotonicTime + seconds
        while let next = jobs.indices.min(by: { jobs[$0].deadline < jobs[$1].deadline }),
            jobs[next].deadline <= end
        {
            let job = jobs.remove(at: next)
            monotonicTime = job.deadline
            if includeCancelled || !job.ticket.cancelled { job.fire() }
        }
        monotonicTime = end
    }
}

@MainActor
func settle(_ condition: () -> Bool, _ reason: String) async {
    for _ in 0..<1000 {
        if condition() { return }
        await Task.yield()
    }
    precondition(condition(), reason)
}
