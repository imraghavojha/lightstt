import Foundation

private final class Budget: @unchecked Sendable {
    private let lock = NSLock()
    let start = DispatchTime.now()
    private var marks = [Int]()
    var readings: [Int] { lock.withLock { marks } }
    var us: Int { Int((DispatchTime.now().uptimeNanoseconds - start.uptimeNanoseconds) / 1000) }
    func mark(_ event: Int) {
        let t = us
        lock.withLock { marks += [event, t] }
    }
    func exact(_ delay: Int) -> PasteObservation.Result {
        mark(1)
        guard us >= 355000 else { return .unchanged }
        let initial = DispatchTime.now()
        let ready = DispatchSemaphore(value: 0)
        let response = DispatchSource.makeTimerSource(
            flags: .strict, queue: .global(qos: .userInitiated))
        response.setEventHandler { [self] in
            mark(2)
            ready.signal()
        }
        response.schedule(deadline: initial + .milliseconds(delay))
        response.activate()
        defer { response.cancel() }
        precondition(ready.wait(timeout: initial + .seconds(2)) == .success)
        precondition(DispatchTime.now() >= initial + .milliseconds(delay))
        mark(3)
        return .observed
    }
}
@main enum ProofClock {
    @MainActor static func main() async {
        var failures = 0
        let runs = Int(CommandLine.arguments[1])!
        for i in 1...runs {
            let b = Budget()
            let delay = i % 4 == 0 ? 205 : 120
            let proof = PasteObservation(duration: .milliseconds(2400)) { confirmed in
                b.mark(confirmed ? 4 : 5)
            }
            proof.observe(changed: {
                b.mark(0)
                return true
            }) { _ in b.exact(delay) }
            let deadline = await proof.confirmedReturnDeadline()
            let onTime = deadline.map { DispatchTime.now() < $0 } ?? false
            b.mark(6)
            let observed = await proof.confirmation()
            let marks = b.readings
            let readCount = stride(from: 0, to: marks.count, by: 2).filter { marks[$0] == 1 }.count
            let success =
                observed && (deadline != nil) == (delay == 120) && onTime == (delay == 120)
                && readCount <= 4
            if !success { failures += 1 }
            print("LAB budget.row", [i, delay, success ? 1 : 0, onTime ? 1 : 0] + marks)
            fflush(stdout)
        }
        print("LAB budget.all", [runs, failures])
        if failures > 0 { exit(1) }
    }
}
