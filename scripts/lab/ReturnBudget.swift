import Foundation

private final class Times: @unchecked Sendable {
    let start = DispatchTime.now().uptimeNanoseconds
    private let lock = NSLock()
    private var times: [Int] = []
    var ms: Int { Int((DispatchTime.now().uptimeNanoseconds - start) / 1_000_000) }
    func note(_ code: Int) {
        let time = ms
        lock.withLock { times.append(10000 * code + time) }
    }
    func audit(_ fields: [Int]) {
        print("LAB budget.time", fields + lock.withLock { times })
        fflush(stdout)
    }
}

@main
enum ReturnBudget {
    @MainActor
    static func main() async {
        var failures = 0
        for index in 0..<60 {
            let mode = index % 5
            let hint = [0, 66, 0, 0, 0][mode]
            let cost = [110, 0, 0, 0, 0][mode]
            let appear = [355, 355, 432, 0, 1100][mode]
            let span = Times()
            let note = PasteObservation(duration: .milliseconds(2400)) { ok in span.note(ok ? 5 : 6)
            }
            note.observe(changed: {
                span.note(2)
                if hint != 0 { Thread.sleep(forTimeInterval: Double(hint) / 1000) }
                span.note(3)
                return true
            }) { _ in
                span.note(1)
                guard span.ms >= appear else { return .unchanged }
                if cost != 0 { Thread.sleep(forTimeInterval: Double(cost) / 1000) }
                span.note(4)
                return .observed
            }
            let allowed = await note.confirmedReturnDeadline()
            let returned = span.ms
            let sent = allowed != nil && DispatchTime.now() < allowed!
            span.note(sent ? 7 : 8)
            let observed = await note.confirmation()
            span.note(9)
            let valid = (mode != 4) == sent && observed
            if !valid { failures += 1 }
            span.audit([index, mode, valid ? 1 : 0, returned])
        }
        print("LAB budget.failures", [failures])
        if failures > 0 { exit(1) }
    }
}
