// Independent stock AppKit control, run with the same accessory policy.
import AppKit

@main @MainActor enum UnhideControl {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Task { @MainActor in await observe() }
        app.run()
    }
    static func delay(_ ms: UInt64) async {
        try! await Task.sleep(nanoseconds: ms * 1_000_000)
    }
    static func observe() async {
        await delay(500)
        let window = NSWindow(
            contentRect: NSRect(x: 120, y: 200, width: 750, height: 508),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        for i in 0..<4 {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            await delay(500)
            precondition(NSApp.isActive && window.isKeyWindow && window.isVisible)
            NSApp.hide(nil)
            for _ in 0..<300 {
                if NSApp.isHidden { break }
                await delay(10)
            }
            precondition(NSApp.isHidden)
            if i % 2 == 1 { await delay(400) }
            if i < 2 { NSApp.unhide(nil) } else { NSApp.unhideWithoutActivation() }
            await delay(3100)
            let observed = [
                NSApp.isHidden, NSApp.isActive, window.isKeyWindow, window.isVisible,
                NSApp.keyWindow === window,
            ]
            print("LAB settings.vanilla", [i] + observed.map { $0 ? 1 : 0 })
            fflush(stdout)
        }
        NSApp.terminate(nil)
    }
}
