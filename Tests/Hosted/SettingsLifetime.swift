// Injected only in a disposable hosted test. No synthetic events leave this application.
import AppKit

@MainActor enum SettingsLifetime {
    private final class Retired {
        weak var window: NSWindow?
        weak var host: NSView?

        @MainActor init(_ window: NSWindow) {
            self.window = window
            host = window.contentView
        }
    }

    private static let start = ProcessInfo.processInfo.systemUptime
    private static var elapsed: Int {
        let began = start
        return Int(1000 * (ProcessInfo.processInfo.systemUptime - began))
    }
    private static var round = 0
    private static weak var tracked: NSWindow?
    private static var unhideFaults = 0

    private static func mark(_ code: Int) {
        let w = tracked
        let flags = [
            NSApp.isActive, NSApp.isHidden, w?.isVisible == true, w?.isKeyWindow == true,
            NSApp.keyWindow === w, w?.isMiniaturized == true, w?.firstResponder != nil,
            w?.contentView != nil, w?.isOnActiveSpace == true, w?.title == "LightTTS",
            NSWorkspace.shared.frontmostApplication?.processIdentifier == getpid(),
        ]
        print("LAB settings.state", [round, code, elapsed] + flags.map { $0 ? 1 : 0 })
        fflush(stdout)
    }

    private static func owners(_ closed: [Retired]) {
        let masks = closed.map { item -> Int in
            guard let w = item.window else { return item.host == nil ? 0 : 1 }
            let bits = [
                item.host != nil, true, w.isVisible, w.isKeyWindow, w.isMainWindow,
                w.delegate != nil, w.contentView != nil, w.parent != nil, w.isMiniaturized,
                w === NSApp.keyWindow, w === NSApp.mainWindow, NSApp.windows.contains(w),
                NSApp.currentEvent?.window === w, w.firstResponder === w, w.attachedSheet != nil,
            ]
            return bits.enumerated().reduce(0) { $0 | ($1.element ? 1 << $1.offset : 0) }
        }
        print("LAB settings.owners", [round, elapsed] + masks)
        fflush(stdout)
    }

    private static func require(_ ok: Bool, _ code: Int) {
        if !ok {
            mark(code)
            print("LAB settings.fault", [round, code])
            fflush(stdout)
            exit(41)
        }
    }

    private static func pause(_ ms: UInt64 = 10) async {
        try! await Task.sleep(nanoseconds: ms * 1_000_000)
    }

    private static func wait(_ code: Int, _ ready: () -> Bool) async {
        for _ in 0..<300 {
            if ready() { return }
            await pause()
        }
        require(false, code)
    }

    private static var active: Bool {
        guard let window = NSApp.keyWindow, window.title == "LightTTS" else { return false }
        return NSApp.isActive && window.isVisible && !window.isMiniaturized
            && window.contentView != nil && window.isKeyWindow && window.firstResponder != nil
    }

    private static func click(_ window: NSWindow, _ row: Int) {
        let offset: Double = [75, 122, 157, 192][row]
        let hit = NSPoint(x: 84, y: window.frame.height - offset)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = NSEvent.mouseEvent(
                with: type, location: hit, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            NSApp.postEvent(event, atStart: false)
        }
    }

    // Keep strong references inside this operation so that observing the next
    // window cannot inadvertently keep its predecessor alive.
    private static func visit(
        _ app: AppController, _ menu: MenuBarController,
        _ previous: NSRect?
    ) async -> (Retired, NSRect) {
        mark(60)
        menu.openSettingsWindow()
        await wait(1) { active }
        let w = NSApp.keyWindow!
        tracked = w
        if let previous {
            require(w.frame == previous, 2)
        }
        let adjusted = w.frame.insetBy(dx: round % 2 == 1 ? -12 : 12, dy: round % 2 == 1 ? -7 : 7)
            .offsetBy(dx: round % 2 == 1 ? 5 : -5, dy: round % 2 == 1 ? 4 : -4)
        w.setFrame(adjusted, display: true)
        menu.openSettingsWindow()
        await pause(135)
        require(NSApp.keyWindow === w && w.frame == adjusted, 3)
        require(NSApp.windows.filter { $0.title == "LightTTS" && $0.isVisible }.count == 1, 4)

        if round % 10 == 2 {
            w.miniaturize(nil)
            await wait(5) { w.isMiniaturized }
            menu.openSettingsWindow()
            await wait(6) { active && NSApp.keyWindow === w }
            await pause(400)
        }
        if [4, 6, 8].contains(round % 10) {
            mark(70)
            NSApp.hide(nil)
            await wait(7) { NSApp.isHidden }
            if round % 10 == 6 { await pause(400) }
            mark(71)
            let passive = CommandLine.arguments.contains("--passive") && round % 10 != 8
            if round % 10 == 8 {
                menu.openSettingsWindow()
            } else if passive {
                NSApp.unhideWithoutActivation()
            } else {
                NSApp.unhide(nil)
            }
            mark(72)
            if passive {
                await wait(75) { !NSApp.isHidden && w.isVisible }
                await pause(400)
                require(!NSApp.isActive && !w.isKeyWindow && w.frame == adjusted, 76)
                menu.openSettingsWindow()
            }
            for _ in 0..<300 {
                if active && NSApp.keyWindow === w { break }
                await pause()
            }
            mark(73)
            if !active || NSApp.keyWindow !== w {
                // Record a hard failure but still exercise the other window
                // paths to distinguish focus and host lifetime failures.
                unhideFaults += 1
                menu.openSettingsWindow()
            }
            await wait(8) { active && NSApp.keyWindow === w }
            await pause(200)
            mark(74)
        }
        let labels = ["Library", "Configuration", "Sound", "Models"]
        for row in [3, 1, 2, 0] {
            mark(40 + row)
            require(app.settingsSelection != labels[row], 9)
            click(w, row)
            await wait(10 + row) { app.settingsSelection == labels[row] }
            await pause(90)
            w.displayIfNeeded()
            require(
                active && NSApp.keyWindow === w && app.settingsSelection == labels[row], 20 + row)
        }
        let frame = w.frame
        let retired = Retired(w)
        mark(50)
        w.performClose(nil)
        require(!w.isVisible, 30)
        if round % 2 == 1 {
            menu.openSettingsWindow()
            await wait(31) { active && NSApp.keyWindow !== w }
            require(app.settingsSelection == labels[0], 32)
        }
        mark(51)
        return (retired, frame)
    }

    // Diagnostic experiment on macOS 26. Never synthesize events in the app.
    // Does AppKit hold the most recent window only until the next event?
    private static func followup(_ closed: [Retired]) async {
        if CommandLine.arguments.contains("--panel") {
            let panel = NSPanel(
                contentRect: NSRect(x: 240, y: 230, width: 400, height: 160),
                styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: true)
            panel.isFloatingPanel = true
            panel.animationBehavior = .none
            panel.orderFrontRegardless()
            await pause(300)
            panel.orderOut(nil)
            await pause(300)
            owners(closed)
        }
        if CommandLine.arguments.contains("--event") {
            let event = NSEvent.otherEvent(
                with: .applicationDefined, location: .zero, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0, context: nil,
                subtype: 0, data1: 0, data2: 0)!
            NSApp.postEvent(event, atStart: false)
            await pause(300)
            owners(closed)
        }
        if CommandLine.arguments.contains("--hide") {
            NSApp.hide(nil)
            await wait(87) { NSApp.isHidden }
            await pause(300)
            owners(closed)
        }
    }

    /// A menu command issued while the accessory is still hiding can
    /// leave NSApp.keyWindow set while the actual window is not key.
    private static func reenter(_ app: AppController, _ menu: MenuBarController) async {
        menu.openSettingsWindow()
        await wait(90) { active }
        let w = NSApp.keyWindow!
        tracked = w
        let frame = w.frame
        var lag = 0
        for i in 0..<64 {
            round = i + 1
            NSApp.hide(nil)
            await wait(91) { NSApp.isHidden }
            if i % 4 == 3 { await pause(140) }
            menu.openSettingsWindow()
            if NSApp.keyWindow === w && !w.isKeyWindow { lag += 1 }
            await wait(92) { active && NSApp.keyWindow === w }
            await pause(95)
            require(active && w.frame == frame && NSApp.keyWindow === w, 93)
            let library = i.isMultiple(of: 2)
            let requested = library ? "Library" : "Sound"
            require(app.settingsSelection != requested, 94)
            click(w, library ? 0 : 2)
            await wait(95) { app.settingsSelection == requested }
            await pause(95)
        }
        print("LAB settings.active", [round, lag])
        fflush(stdout)
        w.performClose(nil)
        require(!w.isVisible, 96)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }

    static func run(_ app: AppController, _ menu: MenuBarController) async {
        await pause(500)
        app.selectSettings("Sound")
        if CommandLine.arguments.contains("--reenter") {
            await reenter(app, menu)
            return
        }
        var closed = [Retired]()
        var frame: NSRect?
        for turn in 1...20 {
            round = turn
            let result = await visit(app, menu, frame)
            closed.append(result.0)
            frame = result.1
            await pause(100)
            if turn.isMultiple(of: 5) { owners(closed) }
        }
        await wait(33) { closed.allSatisfy { $0.host == nil } }
        for _ in 0..<300 {
            if closed.allSatisfy({ $0.window == nil }) { break }
            await pause()
        }
        owners(closed)
        let complete = closed.allSatisfy { $0.window == nil }
        if CommandLine.arguments.contains("--after") {
            await followup(closed)
        }
        require(complete, 34)
        require(unhideFaults == 0, 81)
        print(
            "LAB settings.result",
            [
                round, round * 4, round / 2, round / 10, round * 3 / 10,
                closed.filter { $0.window == nil }.count, closed.filter { $0.host == nil }.count,
            ])
        fflush(stdout)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
