import AppKit

private final class SilentWindow: NSWindow {
    override func keyDown(with event: NSEvent) {}
    override func keyUp(with event: NSEvent) {}
}

@main @MainActor
final class SpaceReceiver: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPACE_TEMP"]!)
    private var window: NSWindow!

    static func main() {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let receiver = SpaceReceiver()
        app.delegate = receiver
        withExtendedLifetime(receiver) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        window = SilentWindow(
            contentRect: NSRect(x: 40, y: 50, width: 640, height: 400),
            styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.delegate = self
        window.collectionBehavior = [.fullScreenPrimary]
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        Task {
            while !window.isKeyWindow || !NSApp.isActive {
                try await Task.sleep(nanoseconds: 30_000_000)
            }
            for name in ["enter", "leave", "return", "back", "end"] {
                try Data().write(to: directory.appendingPathComponent("ready-" + name))
                while !FileManager.default.fileExists(
                    atPath: directory.appendingPathComponent(name).path)
                {
                    try await Task.sleep(nanoseconds: 20_000_000)
                }
                if name == "end" { exit(0) }
                let full = !window.styleMask.contains(.fullScreen)
                window.toggleFullScreen(nil)
                while window.styleMask.contains(.fullScreen) != full || !finishedTransition {
                    try await Task.sleep(nanoseconds: 25_000_000)
                }
                finishedTransition = false
            }
        }
    }

    private var finishedTransition = false
    func windowDidEnterFullScreen(_ notification: Notification) { finishedTransition = true }
    func windowDidExitFullScreen(_ notification: Notification) { finishedTransition = true }
}
