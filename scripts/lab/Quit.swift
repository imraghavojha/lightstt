import AppKit

/// Isolate AppKit termination scheduling from capture, the archive and the model.
/// The same task and reply pattern as the application delegate.
@MainActor
private final class Observer: NSObject, NSApplicationDelegate {
    func mark(_ step: String) {
        print(step)
        fflush(stdout)
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        mark("launched")
        switch CommandLine.arguments[1] {
        case "dispatch":
            DispatchQueue.main.async {
                RunLoop.main.perform { MainActor.assumeIsolated { self.request() } }
            }
        case "loop":
            RunLoop.main.perform { MainActor.assumeIsolated { self.request() } }
        case "event":
            perform(#selector(request), with: nil, afterDelay: 0.05)
        default:
            preconditionFailure()
        }
    }

    @objc func request() {
        mark("requested")
        NSApp.terminate(nil)
        mark("returned")
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        mark("delegate")
        Task {
            mark("finishing")
            await withCheckedContinuation { continuation in
                DispatchQueue.global().async { continuation.resume() }
            }
            mark("reply")
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}

@main
struct Quit {
    @MainActor
    static func main() {
        let delegate = Observer()
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}
