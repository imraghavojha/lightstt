import AppKit
import Foundation

@main @MainActor
enum PopupClicks {
    private static func pause(_ ms: UInt64 = 180) async {
        try! await Task.sleep(nanoseconds: ms * 1_000_000)
    }
    private static func postClick(_ point: NSPoint, in view: NSView) {
        let window = view.window!
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = NSEvent.mouseEvent(
                with: type, location: view.convert(point, to: nil), modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, eventNumber: 1, clickCount: 1,
                pressure: type == .leftMouseDown ? 1 : 0)!
            NSApp.postEvent(event, atStart: false)
        }
    }

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Task { @MainActor in
            let popup = PopupPresenter()
            var count = 0
            var failures = 0
            popup.cancel = { count += 1 }
            await pause()
            for style in ["Mini", "Island"] {
                UserDefaults.standard.set(style, forKey: "recordingWindow")
                for (i, state) in [
                    "done", "processing", "loading", "error", "error", "error", "error",
                    "recording", "processing",
                ].enumerated() {
                    popup.show(
                        state: state, message: state == "error" ? "Input lost" : "",
                        copiedToClipboard: state == "done")
                    await pause(480)
                    precondition(popup.visible)
                    let view = popup.view
                    let button = view.subviews.compactMap { $0 as? NSButton }.first!
                    let label = view.subviews.compactMap { $0 as? NSTextField }.first
                    var point = NSPoint(x: button.frame.midX, y: button.frame.midY)
                    if i == 0 || i == 7 {
                        point = NSPoint(x: view.bounds.midX, y: view.bounds.midY)
                    }
                    if i == 4 { point = NSPoint(x: label!.frame.midX, y: label!.frame.midY) }
                    if i == 5 { point = NSPoint(x: label!.frame.minX - 6, y: label!.frame.midY) }
                    if i == 6 { point = NSPoint(x: 10, y: 10) }
                    let before = count
                    let hit = view.hitTest(point)
                    postClick(point, in: view)
                    await pause()
                    let expected = [0, 6, 7].contains(i) ? 0 : 1
                    print(
                        "LAB popup.click",
                        [
                            style == "Mini" ? 0 : 1, i,
                            hit === button ? 1 : hit === label ? 2 : hit === view ? 3 : 4,
                            count - before, expected,
                        ])
                    fflush(stdout)
                    if count - before != expected { failures += 1 }
                    popup.hide()
                    await pause(60)
                }
            }
            if failures > 0 { exit(1) }
            NSApp.terminate(nil)
        }
        app.run()
    }
}
