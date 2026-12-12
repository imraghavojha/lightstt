// Standalone AppKit timing control. No accessibility events or other app controls.
import AppKit

@main @MainActor enum Order {
    final class Closed {
        weak var window: NSWindow?
        init(_ window: NSWindow) { self.window = window }
        var mask: Int {
            guard let window else { return 0 }
            let flags = [
                true, window.isVisible, window.isKeyWindow, window.isMainWindow,
                NSApp.keyWindow === window, NSApp.mainWindow === window,
                NSApp.windows.contains(window), window.delegate != nil,
            ]
            return flags.enumerated().reduce(0) { $0 | ($1.element ? 1 << $1.offset : 0) }
        }
    }
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Task { @MainActor in await run() }
        app.run()
    }
    static func delay(_ ms: UInt64) async { try! await Task.sleep(nanoseconds: ms * 1_000_000) }
    static func wait(_ ready: () -> Bool) async -> Int {
        for i in 0..<100 {
            if ready() { return i }
            await delay(10)
        }
        return -1
    }
    static func visit(_ mode: Int, _ index: Int) async -> Closed {
        let w = NSWindow(
            contentRect: NSRect(x: 120, y: 200, width: 750, height: 508),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.contentView = NSTextField(labelWithString: "Test")
        let active = { NSApp.isActive && w.isVisible && w.isKeyWindow && NSApp.keyWindow === w }
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
        let startup = await wait(active)
        await delay(75)
        NSApp.hide(nil)
        let hidden = await wait { NSApp.isHidden }
        if index % 2 == 1 { await delay(225) }
        if mode == 1 || mode == 3 { NSApp.unhideWithoutActivation() }
        if mode == 4 { NSApp.unhide(nil) }
        if mode >= 2 && mode <= 3 { w.makeKeyAndOrderFront(nil) }
        NSApp.activate(ignoringOtherApps: true)
        if mode < 2 || mode == 4 { w.makeKeyAndOrderFront(nil) }
        if mode == 5 {
            _ = await wait { NSApp.isActive }
            w.makeKeyAndOrderFront(nil)
        }
        let first = await wait(active)
        await delay(135)
        let flags = [
            NSApp.isActive, NSApp.isHidden, w.isVisible, w.isKeyWindow, NSApp.keyWindow === w,
            w.isMainWindow, NSApp.mainWindow === w, active(),
        ]
        print("LAB access.order", [index, mode, startup, hidden, first] + flags.map { $0 ? 1 : 0 })
        fflush(stdout)
        let result = Closed(w)
        w.performClose(nil)
        w.contentView = nil
        DispatchQueue.main.async { withExtendedLifetime(w) {} }
        return result
    }
    static func run() async {
        await delay(350)
        var completed = [Closed]()
        for index in 0..<12 {
            for step in [0, 2, 4, 1, 3, 5] {
                let w = await visit((step + index) % 6, index)
                completed.append(w)
                await delay(100)
            }
            print("LAB access.release", [index] + completed.map(\.mask).suffix(12))
            fflush(stdout)
        }
        await delay(3000)
        print("LAB access.closed", completed.map(\.mask))
        fflush(stdout)
        NSApp.terminate(nil)
    }
}
