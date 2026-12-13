import Foundation
#if canImport(Darwin)
    import Darwin
#else
    import Glibc
#endif

private final class Witness: @unchecked Sendable {
    private let lock = NSLock()
    private var started = 0
    private var reaped = 0
    private var fatalSignal: Int32 = 0

    func observe(_ child: HelperProcess, _ event: HelperProcess.Event) {
        precondition(child.role == .download)
        lock.withLock {
            switch event {
            case .spawned:
                precondition(child.sample { $0 > 0 } == true)
                started += 1
            case .reaped(let status, _):
                precondition(child.sample { $0 } == nil && status != nil)
                fatalSignal = status! & 0x7f
                reaped += 1
            default: break
            }
        }
    }

    func verify(_ mode: String?) {
        lock.withLock {
            precondition(started == 1 && reaped == 1)
            if mode == "crash" || mode == "ignore" { precondition(fatalSignal == SIGKILL) }
        }
    }
}

@main enum TestDownload {
    static func main() async throws {
        let witness = Witness()
        let mode = ProcessInfo.processInfo.environment["MODE"]
        HelperProcess.observe { witness.observe($0, $1) }
        defer {
            HelperProcess.observe(nil)
            witness.verify(mode)
        }
        let model = Model(name: CommandLine.arguments[1])
        let base = URL(fileURLWithPath: model.name)
        if CommandLine.arguments.count == 2 {
            let rejected = mode == "reject" || mode == "crash"
            do {
                try await HelperDownload.run(model)
                if rejected { exit(6) }
            } catch is SpeechError {
                if !rejected { exit(7) }
            }
            return
        }
        let worker = Task { try await HelperDownload.run(model) }
        let end = ProcessInfo.processInfo.systemUptime + 4
        while !FileManager.default.fileExists(atPath: base.path) {
            guard ProcessInfo.processInfo.systemUptime < end else { exit(4) }
            try await Task.sleep(nanoseconds: 5_000_000)
        }
        for _ in 0..<50 { worker.cancel() }
        do {
            try await worker.value
            guard ProcessInfo.processInfo.environment["MODE"] == "race" else { exit(3) }
            return
        } catch is CancellationError {}
    }
}
