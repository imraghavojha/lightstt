import Darwin
import Foundation

private final class Ledger: @unchecked Sendable {
    let start = DispatchTime.now()
    var elapsed: Int {
        Int((DispatchTime.now().uptimeNanoseconds - start.uptimeNanoseconds) / 1_000_000)
    }
    let lock = NSLock()
    private var intervals = [Int]()
    func measure(_ mode: Int) {
        let began = DispatchTime.now()
        let startDate = Date()
        let quality = Int(qos_class_self().rawValue)
        let offset = elapsed
        // Compare the original simulated read to a peer that actually has a
        // response ready after 110 ms, independent of the reader's thread.
        if mode % 2 == 0 {
            Thread.sleep(forTimeInterval: 0.11)
        } else {
            let ready = DispatchSemaphore(value: 0)
            let response = DispatchSource.makeTimerSource(
                flags: .strict, queue: .global(qos: .userInitiated))
            response.setEventHandler { ready.signal() }
            response.schedule(deadline: began + .milliseconds(110))
            response.activate()
            precondition(ready.wait(timeout: .now() + 2) == .success)
            response.cancel()
        }
        let cost = Int((DispatchTime.now().uptimeNanoseconds - began.uptimeNanoseconds) / 1000)
        let costDate = Int(Date().timeIntervalSince(startDate) * 1_000_000)
        lock.withLock { intervals += [quality, offset, cost, costDate, elapsed] }
    }
    var rows: [Int] { lock.withLock { intervals } }
}

@main
enum ReadCost {
    static func main() async {
        var missed = [0, 0, 0, 0]
        var lateOrUnconfirmed = 0
        for round in 0..<90 {
            for arm in [0, 1, 3, 2] {
                let mode = (round + arm) % 4
                let info = ProcessInfo.processInfo
                let activity =
                    mode >= 2
                    ? info.beginActivity(
                        options: [.latencyCritical, .userInitiatedAllowingIdleSystemSleep],
                        reason: "Confirm paste") : nil
                let ledger = Ledger()
                let proof = PasteObservation(duration: .milliseconds(2400)) { _ in }
                proof.observe(changed: { true }) { _ in
                    guard ledger.elapsed >= 355 else { return .unchanged }
                    ledger.measure(mode)
                    return .observed
                }
                let authorized = await proof.confirmedReturnDeadline()
                let done = ledger.elapsed
                let matched = await proof.confirmation()
                if let activity { info.endActivity(activity) }
                let settled = ledger.rows
                if authorized == nil { missed[mode] += 1 }
                if !matched || settled.count != 5 || (authorized != nil && settled.last! >= 550) {
                    lateOrUnconfirmed += 1
                }
                print(
                    "LAB read.time",
                    [round, mode, done, authorized == nil ? 0 : 1, matched ? 1 : 0] + settled)
                fflush(stdout)
            }
        }
        print("LAB read.missed", missed + [lateOrUnconfirmed])
        precondition(missed.allSatisfy { $0 == 0 } && lateOrUnconfirmed == 0)
    }
}
