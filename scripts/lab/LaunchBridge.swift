import Foundation
import AppKit

/// Only inside two scratch signed bundles. Launch Services controls the
/// allocator at process start. Fixture inputs arrive after that point.
enum LaunchBridge {
    static func install() {
        let command = CommandLine.arguments
        let location = command[command.firstIndex(of: "--launch-probe")! + 1]
        let folder = URL(fileURLWithPath: location, isDirectory: true)
        let fields = try! JSONDecoder().decode(
            [String: String].self,
            from: Data(contentsOf: folder.appendingPathComponent("config")))
        for (name, value) in fields {
            precondition(name.hasPrefix("LIGHTTTS_") || name.hasPrefix("LAB_"))
            precondition(setenv(name, value, 1) == 0)
        }
        let env = ProcessInfo.processInfo.environment
        precondition(env["LIGHTTTS_TRACE"] == "1")
        precondition(env["LAB_HOSTED_APP"] == "1")
        for (leaf, fd, mode) in [
            ("input", STDIN_FILENO, O_RDONLY), ("app.log", STDERR_FILENO, O_WRONLY | O_APPEND),
        ] {
            let source = open(folder.appendingPathComponent(leaf).path, mode)
            precondition(source >= 0 && dup2(source, fd) == fd)
            if source != fd { close(source) }
        }
        let compact = env["MallocSpaceEfficient"] == "1" ? 1 : 0
        let pid = ProcessInfo.processInfo.processIdentifier
        let row = [Int(pid), compact]
        try! JSONEncoder().encode(row).write(
            to: folder.appendingPathComponent("pid"), options: .atomic)
        _ = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: nil
        ) { _ in
            try! Data([1]).write(to: folder.appendingPathComponent("closed"), options: .atomic)
        }
    }
}
