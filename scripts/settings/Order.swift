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
                NSApp.currentEvent?.window === window, window.contentView != nil,
                window.firstResponder === window, window.attachedSheet != nil,
            ]
            return flags.enumerated().reduce(0) { $0 | ($1.element ? 1 << $1.offset : 0) }
        }
    }
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Task { @MainActor in
            if CommandLine.arguments.contains("--release") { await lifetime() } else { await run() }
        }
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
    // Independent of SwiftUI, menu status or the product's window delegate.
    // Run in an accessory on a fresh hosted machine. All events are in-process.
    private static func close(_ mode: Int) async -> Closed {
        let w = NSWindow(
            contentRect: NSRect(x: 96, y: 172, width: 600, height: 432),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.contentView = NSTextField(labelWithString: "Test")
        if mode == 4 {
            w.isExcludedFromWindowsMenu = true
            w.isRestorable = false
        }
        if mode == 8 { w.animationBehavior = .none }
        if mode == 9 { w.tabbingMode = .disallowed }
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
        let ready = await wait {
            NSApp.isActive && w.isVisible && w.isKeyWindow && NSApp.keyWindow === w
        }
        precondition(ready >= 0)
        await delay(90)
        let weakReference = Closed(w)
        autoreleasepool {
            if mode == 2 {
                w.endEditing(for: nil)
                w.makeFirstResponder(nil)
            }
            if mode == 3 { w.orderOut(nil) }
            if mode == 3 || mode == 5 { w.close() } else { w.performClose(nil) }
            w.contentView = nil
            precondition(!w.isVisible)
            if mode == 6 { NSApp.deactivate() }
            if mode == 7 {
                // Test an idle run loop's reference to the last event. This
                // application-defined event has no window and no default action.
                let event = NSEvent.otherEvent(
                    with: .applicationDefined, location: .zero, modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0, context: nil,
                    subtype: 0, data1: 0, data2: 0)!
                NSApp.postEvent(event, atStart: false)
            }
            if mode != 1 { DispatchQueue.main.async { withExtendedLifetime(w) {} } }
        }
        return weakReference
    }

    private static func lifetime() async {
        await delay(350)
        var completed = [Closed]()
        for trial in 0..<8 {
            for step in [0, 3, 5, 1, 8, 7, 2, 4, 9, 6] {
                let mode = (step + trial) % 10
                let item = await close(mode)
                await delay(150)
                let early = autoreleasepool { item.mask }
                await delay(350)
                let flags = autoreleasepool {
                    [
                        trial, mode, early, item.mask, completed.filter { $0.window != nil }.count,
                        NSApp.isActive ? 1 : 0,
                    ]
                }
                print("LAB access.lifetime", flags)
                fflush(stdout)
                completed.append(item)
            }
        }
        await delay(3000)
        print("LAB access.final", completed.map(\.mask))
        fflush(stdout)
        NSApp.terminate(nil)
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
