import AppKit
import ApplicationServices
import LightTTSRuntime

/// One host with two windows, three controls and a synthetic pasteboard.
/// A separate process captures focus, then waits for the host to change it.
@main @MainActor enum FocusChanges {
    private static let token = "LightTTS — 終わり 🧑‍💻"
    private static let sentinel = "before"
    private static let manual = "copied manually"
    private static let board = NSPasteboard.general
    private static let destination = "test.lighttts.focus"
    private static func require(_ condition: Bool, _ line: UInt64 = #line) {
        if !condition {
            print("fault", line)
            fflush(stdout)
            exit(4)
        }
    }

    private static func signal(_ label: String, _ n: Int) {
        print(label, n)
        fflush(stdout)
    }

    enum Mode: Int {
        case normal, field, window, password, initiallySecure, manualCopy, cancelled, afterPaste
        case takeover, revoke, lateCopy, blocked
        case lateField, lateWindow, lateSecure, permanent
        var lateMove: Bool { [.lateField, .lateWindow, .lateSecure, .permanent].contains(self) }
        var shouldCopy: Bool {
            [.field, .window, .password, .initiallySecure, .permanent].contains(self)
        }
        var shouldPaste: Bool { self == .normal || self == .afterPaste || self == .blocked }
    }

    private static var pending: Mode?
    private static var cancelled = false
    private static var swapping = -1

    // Simulate a scheduler interruption after all checks and immediately
    // before posting. An independent process proves the replacement is key.
    static func interleave(_ edge: Int) {
        guard swapping == edge else { return }
        // One external application switch per trial. A repeated safety
        // check must observe that same switch, not request another one.
        swapping = -1
        signal("handoff", edge)
        let limit = ProcessInfo.processInfo.systemUptime + 5
        while !FileManager.default.fileExists(atPath: "switched") {
            require(ProcessInfo.processInfo.systemUptime < limit)
            Thread.sleep(forTimeInterval: 0.005)
        }
    }

    // Installed only in the disposable test executable. Deliberately
    // interleave a competing action at the last external callout.
    static func interrupt(pasting: Bool) {
        if pasting {
            if let pending, pending.lateMove {
                signal("pivot", pending.rawValue)
                // Only stall the disposable publisher at its last callout.
                // The external host verifies that its new field has focus.
                let until = ProcessInfo.processInfo.systemUptime + 5
                while !FileManager.default.fileExists(atPath: "moved") {
                    require(ProcessInfo.processInfo.systemUptime < until)
                    Thread.sleep(forTimeInterval: 0.005)
                }
            }
            if pending == .takeover { copy(manual) }
            if pending == .revoke { cancelled = true }
        } else if pending == .lateCopy {
            copy(manual)
        }
    }

    private final class Target: NSTextView {
        var received = 0
        var returns = 0
        var keyPress = 0
        var occurrences = 0
        var local = 0
        var enabled = 0
        var commandCount = 0
        override func performKeyEquivalent(with event: NSEvent) -> Bool {
            if event.keyCode == 9 { occurrences += 1 }
            return super.performKeyEquivalent(with: event)
        }
        override func keyDown(with event: NSEvent) {
            if event.keyCode == 9 { keyPress += 1 }
            if event.keyCode == 36 {
                returns += 1
                return
            }
            super.keyDown(with: event)
        }
        var userCopy = false
        var block = false
        override func paste(_ sender: Any?) {
            received += 1
            // A loaded editor can accept the event before reading the pasteboard.
            // Block this synthetic destination only, never the publishing app.
            if block { Thread.sleep(forTimeInterval: 1.1) }
            super.paste(sender)
            require(string.utf8.elementsEqual(token.utf8))
            if userCopy { FocusChanges.copy(manual) }
        }
    }

    private static func copy(_ value: String) {
        board.clearContents()
        require(board.setString(value, forType: .string) && board.string(forType: .string) == value)
    }

    @MainActor private final class Host {
        let panel = NSWindow(
            contentRect: NSRect(x: 110, y: 70, width: 720, height: 340), styleMask: .titled,
            backing: .buffered, defer: false)
        let second = NSWindow(
            contentRect: NSRect(x: 165, y: 120, width: 615, height: 275), styleMask: .titled,
            backing: .buffered, defer: false)
        let editor = Target(frame: NSRect(x: 20, y: 105, width: 670, height: 190))
        let alternate = NSTextField(frame: NSRect(x: 24, y: 50, width: 620, height: 32))
        let secure = NSSecureTextField(frame: NSRect(x: 24, y: 8, width: 550, height: 32))
        let other = NSTextView(frame: NSRect(x: 10, y: 12, width: 552, height: 225))
        var lastCount = 0

        init() {
            editor.isRichText = false
            editor.smartInsertDeleteEnabled = false
            editor.isAutomaticTextReplacementEnabled = false
            panel.contentView?.addSubview(editor)
            panel.contentView?.addSubview(alternate)
            panel.contentView?.addSubview(secure)
            second.contentView?.addSubview(other)
            let menu = NSMenu()
            let app = NSMenuItem()
            app.submenu = NSMenu(title: "App")
            menu.addItem(app)
            let item = NSMenuItem()
            let edit = NSMenu(title: "Edit")
            edit.addItem(
                withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
            item.submenu = edit
            menu.addItem(item)
            NSApp.mainMenu = menu
            NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                if let self, event.keyCode == 9 {
                    self.editor.local += 1
                    if event.modifierFlags.contains(.command) { self.editor.commandCount += 1 }
                    if edit.item(at: 0)?.isEnabled == true { self.editor.enabled += 1 }
                }
                return event
            }
        }
        private func focus(_ target: NSView) async {
            let window = target.window!
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            require(window.makeFirstResponder(target))
            window.display()
            try! await Task.sleep(nanoseconds: 165_000_000)
            require(window.isKeyWindow && window.isVisible && window.isOnActiveSpace)
            require(NSWorkspace.shared.frontmostApplication?.processIdentifier == getpid())
            if let field = target as? NSTextField {
                require(
                    field.currentEditor() != nil && field.currentEditor() === window.firstResponder)
            } else {
                require(window.firstResponder === target)
            }
        }
        func execute(_ step: Int, _ mode: Mode) async {
            switch step {
            case 1:
                editor.received = 0
                editor.returns = 0
                editor.keyPress = 0
                editor.occurrences = 0
                editor.local = 0
                editor.commandCount = 0
                editor.enabled = 0
                editor.string = ""
                editor.userCopy = mode == .afterPaste
                editor.block = mode == .blocked
                await focus(mode == .initiallySecure ? secure : editor)
                copy(sentinel)
                lastCount = board.changeCount
            case 7:
                editor.received = 0
                editor.returns = 0
                editor.keyPress = 0
                editor.occurrences = 0
                editor.local = 0
                editor.commandCount = 0
                editor.enabled = 0
                editor.string = ""
                await focus(editor)
            case 8:
                panel.display()
                let inserted = editor.string.utf8.elementsEqual(token.utf8)
                require(editor.string.isEmpty || inserted)
                require(board.string(forType: .string) == sentinel)
                let hostFlags =
                    (panel.isKeyWindow ? 1 : 0) + (panel.firstResponder === editor ? 2 : 0)
                let components = [
                    editor.local, editor.commandCount, editor.enabled, editor.occurrences,
                    editor.keyPress,
                ]
                let vCounts = components.reduce(0) { $0 * 10 + $1 }
                signal("route", hostFlags * 100000 + vCounts)
                signal("receipt", 100 * editor.returns + 10 * editor.received + (inserted ? 1 : 0))
            case 3:
                switch mode {
                case .field: await focus(alternate)
                case .password: await focus(secure)
                case .window: await focus(other)
                case .manualCopy:
                    copy(manual)
                    lastCount = board.changeCount
                default: break
                }
            case 6:
                switch mode {
                case .lateField, .permanent: await focus(alternate)
                case .lateWindow: await focus(other)
                case .lateSecure: await focus(secure)
                default: exit(5)
                }
            case 5:
                try! await Task.sleep(nanoseconds: 185_000_000)
                panel.display()
                require(editor.received == (mode.shouldPaste ? 1 : 0))
                require(editor.string.utf8.elementsEqual((mode.shouldPaste ? token : "").utf8))
                require(
                    alternate.stringValue.isEmpty && secure.stringValue.isEmpty
                        && other.string.isEmpty)
                let user = [Mode.manualCopy, .afterPaste, .takeover, .lateCopy].contains(mode)
                let value = mode.shouldCopy ? token : (user ? manual : sentinel)
                require(board.string(forType: .string)?.utf8.elementsEqual(value.utf8) == true)
                require(
                    (board.changeCount == lastCount) == (mode == .cancelled || mode == .manualCopy))
            default: exit(5)
            }
        }
    }

    @MainActor private final class Publisher {
        let pid: pid_t
        let service = makeNativeInsertionService()
        var captured: FocusTicket?
        init(_ pid: pid_t) { self.pid = pid }
        func trusted() -> Bool {
            NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
                && NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == destination
        }
        func execute(_ step: Int, _ mode: Mode) async {
            require(trusted())
            if step == 9 {
                guard let saved = captured else { exit(8) }
                swapping = mode.rawValue
                UserDefaults.standard.set(true, forKey: "restoreClipboard")
                UserDefaults.standard.set(true, forKey: "sendOnShift")
                let ticket = FocusTicket(shiftHeldAtStop: swapping == 2, receipt: saved.receipt) {
                    await saved.result()
                }
                var submissions = 0
                saved.receipt.onSubmit = { submissions += 1 }
                let outcome = await service.deliver(token, to: ticket, autoPaste: true) { true }
                let observed = await saved.receipt.observedPaste()
                await ClipboardSession.shared.finish()
                let posted = outcome.delivery == .posted
                require(swapping == -1)
                require(posted == saved.receipt.submitted)
                require(submissions == (posted ? 1 : 0))
                require(posted || outcome.delivery == .historyOnly)
                if posted {
                    let duplicate = await service.deliver(token, to: ticket, autoPaste: true) {
                        true
                    }
                    require(duplicate.delivery == .skipped && submissions == 1)
                }
                if let warning = outcome.warning {
                    require(warning.contains("Library") && warning.contains("Focus changed"))
                }
                signal("warned", outcome.warning == nil ? 0 : 1)
                signal("posted", (posted ? 10 : 0) + (observed ? 1 : 0))
                swapping = -1
                captured = nil
                return
            }
            if step == 2 {
                let ticket = service.captureAtStop()
                let state = await ticket.result()
                if mode == .initiallySecure {
                    require(state.disposition == .secure)
                } else {
                    require(state.disposition == .editable)
                }
                captured = ticket
                return
            }
            guard step == 4, let ticket = captured else { exit(6) }
            UserDefaults.standard.set(mode != .permanent, forKey: "restoreClipboard")
            pending = mode
            cancelled = false
            let outcome = await service.deliver(token, to: ticket, autoPaste: mode != .lateCopy) {
                self.trusted() && mode != .cancelled && !cancelled
            }
            require(cancelled == (mode == .revoke))
            pending = nil
            if mode.shouldCopy {
                require(outcome.delivery == .copied && ticket.receipt.submitted)
            } else if mode.shouldPaste {
                let confirmed = await ticket.receipt.observedPaste()
                require(ticket.receipt.submitted)
                require(outcome.delivery == .posted)
                if !confirmed { await ClipboardSession.shared.finish() }
                require(confirmed)
            } else {
                let expected: InsertionOutcome.Delivery =
                    mode.lateMove || [Mode.manualCopy, .takeover, .lateCopy].contains(mode)
                    ? .historyOnly : .skipped
                require(outcome.delivery == expected)
                require(!ticket.receipt.submitted)
            }
            await ClipboardSession.shared.finish()
            captured = nil
        }
    }

    static func main() {
        let env = ProcessInfo.processInfo.environment
        require(
            env["GITHUB_ACTIONS"] == "true" && env["RUNNER_ENVIRONMENT"] == "github-hosted"
                && env["VIRTUAL_RUNNER"] == "yes")
        require(AXIsProcessTrusted() && CGPreflightPostEventAccess())
        let app = NSApplication.shared
        let target =
            Bundle.main.bundleIdentifier == destination
            || Bundle.main.bundleIdentifier == "test.lighttts.other"
        app.setActivationPolicy(target ? .regular : .accessory)
        let host = target ? Host() : nil
        let publisher = target ? nil : Publisher(pid_t(CommandLine.arguments[1])!)
        DispatchQueue.main.async {
            FileHandle.standardInput.readabilityHandler = { input in
                let bytes = input.availableData
                guard bytes.count == 1 else { exit(7) }
                Task { @MainActor in
                    let value = Int(bytes[0])
                    if value == 255 { exit(0) }
                    let step = value / 16
                    let mode = Mode(rawValue: value % 16)!
                    if let host { await host.execute(step, mode) }
                    if let publisher { await publisher.execute(step, mode) }
                    signal("ack", value)
                }
            }
            signal("online", Int(getpid()))
        }
        app.run()
    }
}
