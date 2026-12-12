import Foundation
#if canImport(Darwin)
    import Darwin
#else
    import Glibc
#endif

@main enum TestDownload {
    static func main() async throws {
        let model = Model(name: CommandLine.arguments[1])
        let base = URL(fileURLWithPath: model.name)
        if CommandLine.arguments.count == 2 {
            let rejected = ProcessInfo.processInfo.environment["MODE"] == "reject"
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
