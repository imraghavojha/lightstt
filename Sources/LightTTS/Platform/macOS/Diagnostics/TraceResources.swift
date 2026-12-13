import Darwin
import Foundation
import LightTTSCore
import LightTTSHAL
import LightTTSRuntime

/// The wait owner supplies lifetimes for inference and download children.
/// This registry never launches, retains beyond reap, waits or sends signals.
final class TraceResources: @unchecked Sendable {
    private struct Child {
        let worker: UInt32
        let process: HelperProcess
        let attempt: Diagnostics.Attempt
    }
    private let lock = NSLock()
    private var children: [ObjectIdentifier: Child] = [:]
    private var counter: UInt32 = 0

    func observe(_ process: HelperProcess, event: HelperProcess.Event) {
        let key = ObjectIdentifier(process)
        let log = Diagnostics.shared
        let attempt = log.context()
        let child: Child? = lock.withLock {
            switch event {
            case .spawned:
                counter &+= 1
                let entry = Child(worker: counter, process: process, attempt: attempt)
                children[key] = entry
                return entry
            case .reaped: return children.removeValue(forKey: key)
            default: return children[key]
            }
        }
        guard let child else { return }
        let value = Diagnostics.Value.count(Int(child.worker))
        switch event {
        case .spawned:
            log.trace(.helperSpawned, value: value, attempt: child.attempt)
        case .stopping: log.trace(.helperStopping, value: value, attempt: attempt)
        case .forceRequested: log.trace(.helperKillRequested, value: value, attempt: attempt)
        case .reaped(let status, let requested):
            guard let status else {
                log.trace(.helperWaitFailed, value: value, attempt: attempt)
                return
            }
            // waitpid's Darwin wait status. Report signal separately from
            // whether termination was requested. Never infer exit from kill().
            let signal = status & 0x7f
            let normalDownload = process.role == .download && status == 0
            if signal != 0 && signal != 0x7f {
                log.trace(.helperSignal, value: .signal(signal), attempt: attempt)
            }
            log.trace(
                requested || normalDownload ? .helperExited : .helperExitUnexpected,
                value: value, attempt: attempt)
        }
    }

    func snapshot() -> ([TraceUsage], Int) {
        let live = lock.withLock { children.values.sorted { $0.worker < $1.worker } }
        var result = [TraceUsage(worker: 0, counters: Self.read(getpid()))]
        for child in live.prefix(8) {
            result.append(
                TraceUsage(worker: child.worker, counters: child.process.sample(Self.read)))
        }
        return (result, max(live.count - 8, 0))
    }

    private static func read(_ pid: pid_t) -> TraceUsage.Counters? {
        var sample = LTTraceCounters()
        guard LTReadCounters(pid, &sample) else { return nil }
        return TraceUsage.Counters(
            cpuUS: sample.cpuUS, footprint: sample.footprint,
            peak: sample.peak, resident: sample.resident, readBytes: sample.readBytes,
            writtenBytes: sample.writtenBytes, wakeups: sample.wakeups,
            idleWakeups: sample.idleWakeups, energyNJ: sample.energyNJ)
    }
}
