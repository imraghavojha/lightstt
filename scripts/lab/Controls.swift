import AppKit

/// The same native controls in an empty window. No application controller,
/// SwiftUI graph, custom observations, accessibility permission or HID events.
@main @MainActor
enum ControlCost {
    final class Weak {
        weak var value: NSView?
        init(_ value: NSView) { self.value = value }
    }
    static let box = NSRect(x: 0, y: 0, width: 120, height: 56)
    static func create(_ kind: Int) -> NSView {
        switch kind {
        case 0: return NSScrollView(frame: box)
        case 1: return NSButton(frame: box)
        case 2: return NSTextField(frame: box)
        default: return NSView(frame: box)
        }
    }
    static func main() {
        let app = NSApplication.shared
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        app.setActivationPolicy(.accessory)
        Task { @MainActor in
            for kind in 0...3 {
                for phase in 0...13 {
                    await run(kind, phase)
                }
            }
            exit(0)
        }
        app.run()
    }
    static func pause(_ ms: Int) async {
        try! await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000)
    }
    static func point(_ kind: Int, _ phase: Int, _ step: Int, _ items: [Weak]) async {
        await pause(110)
        print("SNAP", kind, phase, step, items.filter { $0.value != nil }.count)
        fflush(stdout)
        let began = ProcessInfo.processInfo.systemUptime
        while !FileManager.default.fileExists(atPath: "sampled") {
            precondition(ProcessInfo.processInfo.systemUptime - began < 15)
            await pause(24)
        }
        try! FileManager.default.removeItem(atPath: "sampled")
    }
    static func run(_ kind: Int, _ phase: Int) async {
        var w: NSWindow? = NSWindow(
            contentRect: NSRect(x: 100, y: 100, width: 320, height: 140),
            styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w!.isReleasedWhenClosed = false
        weak var weakWindow = w
        var pool: NSView? = create(kind)
        let detached = NSView(frame: box)
        var views = [Weak]()
        if phase != 3 { w!.orderFrontRegardless() }
        func workload(_ count: Int) {
            for _ in 0..<count {
                autoreleasepool {
                    let v = phase == 6 || phase == 7 ? pool! : create(kind)
                    views.append(Weak(v))
                    if phase == 0 { return }
                    if phase == 1 { v.wantsLayer = true }
                    if phase == 8 { v.isHidden = true }
                    if phase == 9 { v.wantsLayer = true }
                    if phase == 10 { v.translatesAutoresizingMaskIntoConstraints = false }
                    let host = phase == 1 || phase == 2 ? detached : w!.contentView!
                    if phase == 11 { v.removeAllToolTips() }
                    if phase == 12 { v.appearance = NSAppearance(named: .aqua) }
                    if phase == 13 { v.setAccessibilityElement(false) }
                    host.addSubview(v)
                    if phase >= 5 { w!.displayIfNeeded() }
                    if phase == 7 { v.prepareForReuse() }
                    v.removeFromSuperview()
                }
            }
        }
        workload(16)
        await point(kind, phase, 0, views)
        views.removeAll()
        for _ in 0..<4 {
            workload(48)
            await pause(14)
        }
        await point(kind, phase, 1, views)
        pool = nil
        w!.close()
        w = nil
        await pause(75)
        print("WINDOW", kind, phase, weakWindow == nil ? 0 : 1)
        await point(kind, phase, 2, views)
    }
}
