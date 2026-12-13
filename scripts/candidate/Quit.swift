import AppKit

// A request to terminate proves nothing. The parent also waits for the
// process status, then verifies the final on-disk shutdown marker.
@main enum Quit {
    @MainActor static func main() {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        guard CommandLine.arguments.count == 2, let pid = pid_t(CommandLine.arguments[1]),
            let app = NSRunningApplication(processIdentifier: pid),
            app.bundleIdentifier == "com.lighttts.app", app.terminate()
        else { exit(1) }
    }
}
