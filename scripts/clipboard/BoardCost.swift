import AppKit
import LightTTSRuntime

@_silgen_name("counters")
private func counters(_ pid: Int32, _ output: UnsafeMutablePointer<UInt64>) -> Int32

@_silgen_name("board_heap")
private func heap(_ output: UnsafeMutablePointer<UInt64>)

// Never inspect the general pasteboard. The seeder and independent reader
// run outside the publishing process's measurement window.
@main enum BoardCost {
    private static func kind(_ index: Int) -> NSPasteboard.PasteboardType {
        NSPasteboard.PasteboardType("test.lighttts.private.data.\(index)")
    }
    private static let arguments = CommandLine.arguments
    private static let group = Int(arguments[2])!
    private static let items = 1
    private static let types = [1, 1, 4, 16][group]
    private static let bytes = [4096, 8 << 20, 4 << 20, 2 << 20][group]
    private static func data(_ index: Int) -> Data {
        Data(repeating: UInt8(index + 1), count: bytes - index)
    }
    static func stage(_ code: Int) {
        var stats = [UInt64](repeating: 0, count: 3)
        heap(&stats)
        let id = UInt64(arguments[1])!
        let header = [id, UInt64(group), UInt64(code)]
        print("LAB board.point", header + stats + sample())
    }
    static var restore = [UInt64]()
    static func now() -> UInt64 { clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) }
    static func sample() -> [UInt64] {
        var usage = [UInt64](repeating: 0, count: 9)
        precondition(counters(getpid(), &usage) == 0)
        return [now(), clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)] + Array(usage[4...6])
    }
    private static func check(_ board: NSPasteboard) throws {
        if arguments[1] == "seed" {
            let writers = (0..<items).map { index -> NSPasteboardItem in
                let item = NSPasteboardItem()
                precondition(item.setString("seed-\(index)", forType: .string))
                for i in 0..<types { precondition(item.setData(data(i), forType: kind(i))) }
                return item
            }
            board.clearContents()
            precondition(board.writeObjects(writers))
            return
        }
        let copied = board.pasteboardItems!
        precondition(copied.count == items)
        for (index, item) in copied.enumerated() {
            for i in 0..<types { precondition(item.data(forType: kind(i)) == data(i)) }
            precondition(item.string(forType: .string) == "seed-\(index)")
        }
    }
    private static func observer(_ mode: String, _ board: NSPasteboard) throws {
        let child = Process()
        child.executableURL = URL(fileURLWithPath: arguments[0])
        child.arguments = [mode, String(group), board.name.rawValue]
        try child.run()
        child.waitUntilExit()
        precondition(child.terminationStatus == 0)
    }
    @MainActor private static func exercise(_ board: NSPasteboard) async throws -> [[UInt64]] {
        let owner = ClipboardSession(board: board, delay: 100_000_000)
        let start = sample()
        let capture = try await Task.detached(priority: .userInitiated) {
            try autoreleasepool { try ClipboardSession.capture(board, restore: true) }
        }.value
        let captured = sample()
        try autoreleasepool {
            try owner.publish("fixture", allowClipboardHistory: false, capture: capture)
            precondition(board.string(forType: .string) == "fixture")
        }
        let published = sample()
        await owner.finish()
        precondition(restore.count == 10)
        return [
            start, captured, published, Array(restore.prefix(5)), Array(restore.suffix(5)),
            sample(),
        ]
    }
    @MainActor private static func repeated(_ app: NSApplication) async throws {
        let policy = Int(arguments[3])!
        let board = NSPasteboard.withUniqueName()
        try await Task.sleep(nanoseconds: 250_000_000)
        func mark(_ index: Int, _ stage: Int) {
            var stats = [UInt64](repeating: 0, count: 3)
            heap(&stats)
            let fields = [Int(arguments[1])!, group, policy, index, stage].map { UInt64($0) }
            print("LAB board.repeated", fields + stats + sample())
            fflush(stdout)
        }
        mark(0, 0)
        for cycle in 1...12 {
            try observer("seed", board)
            let timing = try await exercise(board)
            mark(cycle, 1)
            try await Task.sleep(nanoseconds: 260_000_000)
            mark(cycle, 2)
            try observer("confirm", board)
            board.clearContents()
            try await Task.sleep(nanoseconds: 110_000_000)
            mark(cycle, 3)
            let header = [Int(arguments[1])!, group, policy, cycle].map { UInt64($0) }
            print("LAB board.intervals", header + timing.flatMap { $0 })
        }
        board.releaseGlobally()
        try await Task.sleep(nanoseconds: 2_000_000_000)
        mark(12, 4)
        app.terminate(nil)
    }
    @MainActor static func main() async throws {
        if arguments.count == 5 {
            let app = NSApplication.shared
            app.setActivationPolicy(.accessory)
            Task { @MainActor in
                do { try await repeated(app) } catch { exit(78) }
            }
            app.run()
            return
        }
        if arguments.count == 4 {
            try check(NSPasteboard(name: .init(arguments[3])))
            return
        }
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        try observer("seed", board)
        var rows = try await exercise(board)
        try await Task.sleep(nanoseconds: 800_000_000)
        rows.append(sample())
        try observer("confirm", board)
        print("LAB board.cost", [UInt64(arguments[1])!, UInt64(group)] + rows.flatMap { $0 })
    }
}
