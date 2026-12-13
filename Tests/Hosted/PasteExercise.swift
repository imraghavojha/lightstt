import AppKit
import ApplicationServices
import LightTTSRuntime
import QuartzCore

private final class FaultReceiver: NSTextView {
    var posts = 0
    var began = DispatchTime.now().uptimeNanoseconds
    var readMS = 0
    var sendMS = 0
    var elapsed: Int { Int((DispatchTime.now().uptimeNanoseconds - began) / 1_000_000) }
    var returns = 0
    var correctWhenSent = false
    var expectedField = ""

    override func insertNewline(_ sender: Any?) {
        returns += 1
        sendMS = elapsed
        correctWhenSent = string.utf8.elementsEqual(expectedField.utf8)
    }
    override func paste(_ sender: Any?) {
        posts += 1
        began = DispatchTime.now().uptimeNanoseconds
        switch PasteExercise.mode {
        case "drop": return
        case "slow":
            Thread.sleep(forTimeInterval: 1.1)
            super.paste(sender)
        case "deferred", "burst":
            if posts == 1 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.10) { [weak self] in
                    self?.acceptPaste()
                }
            } else {
                super.paste(sender)
            }
        case "late", "later":
            DispatchQueue.main.asyncAfter(
                deadline: .now() + (PasteExercise.mode == "late" ? 0.105 : 0.275)
            ) { [weak self] in
                self?.acceptPaste()
            }
        case "corrupt":
            insertText(
                String(repeating: "x", count: PasteExercise.samples[0].utf16.count),
                replacementRange: selectedRange())
        default: super.paste(sender)
        }
        if string.utf8.elementsEqual(expectedField.utf8) { readMS = elapsed }
    }
    private func acceptPaste() {
        super.paste(nil)
        readMS = elapsed
    }
}

/// Real pasteboard and native text controls on a disposable, unsigned guest.
/// The keyboard pass requires existing privileges AND the exact synthetic
/// receiver in front. Never ask for permissions or paste into an arbitrary app.
@main @MainActor
enum PasteExercise {
    static func require(_ value: Bool, line: Int = #line) {
        guard value else {
            print("LAB paste.fault", line)
            fflush(stdout)
            exit(2)
        }
    }

    static let samples = [
        "Short phrase.",
        "Unicode 🧑‍💻 🙂 👋 一二三 𝄞 🇮🇳",
        "Combining e\u{301}, punctuation — and a trailing space ",
        String(repeating: "0123456789🙂", count: 12_000) + "end",
        "A first line.\nAnother line.\n\n終わり",
    ]

    static let caseName = ProcessInfo.processInfo.environment["LAB_PASTE"]!
    // Only in the separate missing-AX job, which replaces the pre-paste
    // snapshot with nil in a temporary build of the publisher.
    static let missing = ProcessInfo.processInfo.environment["LAB_NO_RANGE"] == "1"
    static let rollback = ProcessInfo.processInfo.environment["LAB_NO_RESTORE"] != "1"
    static var send: Bool { caseName.hasPrefix("send") }
    static var mode: String { send ? String(caseName.dropFirst(4)) : caseName }
    static var queued: Bool { ["deferred", "burst"].contains(mode) }
    static var native: Bool { mode != "action" }
    static var fault: Bool {
        queued || ["drop", "late", "later", "corrupt", "normal", "cancel", "slow"].contains(mode)
    }

    static func sendKeys() async {
        let index = Int(CommandLine.arguments[2])!
        let pid = Int32(CommandLine.arguments[3])!
        let receiver = NSRunningApplication(processIdentifier: pid)
        require(
            ["test.lighttts.plain", "test.lighttts.rich", "test.lighttts.field"].contains(
                receiver?.bundleIdentifier ?? ""))
        require(AXIsProcessTrusted() && CGPreflightPostEventAccess())
        require(NSWorkspace.shared.frontmostApplication?.processIdentifier == pid)
        let board = NSPasteboard.general
        let initial = board.changeCount
        if send || !rollback {
            var arguments = UserDefaults.standard.volatileDomain(
                forName: UserDefaults.argumentDomain)
            arguments["sendOnShift"] = send
            arguments["restoreClipboard"] = rollback
            UserDefaults.standard.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
        }
        let service = makeNativeInsertionService()
        let captured = service.captureAtStop()
        let focus =
            send
            ? FocusTicket(shiftHeldAtStop: true, receipt: captured.receipt) {
                await captured.result()
            } : captured
        var allowed = true
        var commits = 0
        focus.receipt.onSubmit = {
            commits += 1
            if mode == "cancel" { allowed = false }
        }
        let outcome = await service.deliver(samples[index], to: focus, autoPaste: true) {
            allowed && NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
        }
        require(outcome.delivery == .posted && commits == 1 && focus.receipt.submitted)
        let duplicate = await service.deliver(samples[index], to: focus, autoPaste: true) { true }
        require(duplicate.delivery == .skipped && commits == 1)
        var second: FocusTicket?
        if mode == "burst" {
            try! await Task.sleep(nanoseconds: 105_000_000)
            let next = service.captureAtStop()
            let following = await service.deliver(samples[1], to: next, autoPaste: true) {
                allowed && NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
            }
            require(following.delivery == .posted && next.receipt.submitted)
            second = next
        }
        await ClipboardSession.shared.finish()
        require(board.changeCount != initial)
        let data = try! Diagnostics.shared.export()
        let events =
            (try! JSONSerialization.jsonObject(with: data) as! [String: Any])["events"]
            as! [[String: Any]]
        func count(_ key: String) -> Int { events.filter { $0["event"] as? String == key }.count }
        print(
            "LAB paste.evidence",
            "[\(index),\(count("pastePosted")),\(count("pasteObserved")),\(count("pasteUnconfirmed")),\(count("clipboardRestored"))]"
        )
        fflush(stdout)
        if send {
            let times = [
                "pastePosted", "pasteObserved", "returnPosted", "returnWithheld",
                "clipboardRestored",
            ].map { key in
                (events.first { $0["event"] as? String == key }?["ms"] as? Int) ?? 0
            }
            print("LAB paste.timings", times)
            fflush(stdout)
        }
        if queued {
            let expected = second == nil ? 1 : 2
            let initialObserved = await focus.receipt.observedPaste()
            let nextObserved = await second?.receipt.observedPaste()
            if missing {
                require(!initialObserved && !(nextObserved ?? false))
                require(count("pastePosted") == expected && count("pasteObserved") == 0)
                require(
                    count("pasteUnconfirmed") == expected
                        && count("clipboardRestored") == (rollback ? 1 : 0))
                require(count("returnPosted") == 0 && count("returnWithheld") == (send ? 1 : 0))
                require((outcome.warning != nil) == send)
                exit(0)
            }
            require(initialObserved && (nextObserved ?? true))
            require(count("pastePosted") == expected && count("pasteObserved") == expected)
            require(count("pasteUnconfirmed") == 0 && count("clipboardRestored") == 1)
            require(count("returnPosted") == 0 && count("returnWithheld") == (send ? 1 : 0))
            require((outcome.warning != nil) == send)
            exit(0)
        }
        require(count("pastePosted") == 1 && count("clipboardRestored") == 1)
        require(count("pasteObserved") + count("pasteUnconfirmed") == 1)
        if fault {
            require(
                count("pasteObserved")
                    == (["late", "later", "normal", "cancel", "slow"].contains(mode) ? 1 : 0))
        }
        if send {
            let sent = ["normal", "late", "later"].contains(mode)
            require(count("returnPosted") == (sent ? 1 : 0))
            require(
                count("returnWithheld") == (["drop", "corrupt", "slow"].contains(mode) ? 1 : 0))
            if ["drop", "corrupt", "slow"].contains(mode) { require(outcome.warning != nil) }
        }
        exit(0)
    }

    static func main() {
        let env = ProcessInfo.processInfo.environment
        require(env["GITHUB_ACTIONS"] == "true" && env["RUNNER_ENVIRONMENT"] == "github-hosted")
        let kind = CommandLine.arguments[1]
        if kind == "keys" {
            let app = NSApplication.shared
            app.setActivationPolicy(.accessory)
            DispatchQueue.main.async {
                Task { @MainActor in await sendKeys() }
            }
            app.run()
            return
        }
        if kind == "publish" {
            let index = Int(CommandLine.arguments[2])!
            do {
                try ClipboardSession.shared.write(samples[index], allowClipboardHistory: false)
            } catch {
                require(false)
            }
            exit(0)
        }
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        DispatchQueue.main.async {
            Task { @MainActor in
                await run(kind)
                exit(0)
            }
        }
        app.run()
    }

    static func run(_ kind: String) async {
        let window = NSWindow(
            contentRect: NSRect(x: 100, y: 100, width: 640, height: 320),
            styleMask: [.titled, .closable], backing: .buffered, defer: false)
        let root = window.contentView!
        let field = NSTextField(frame: NSRect(x: 10, y: 110, width: 595, height: 28))
        let view = FaultReceiver(frame: root.bounds)
        view.isRichText = kind == "rich"
        if kind == "field" { root.addSubview(field) } else { root.addSubview(view) }
        let menu = NSMenu()
        let appItem = NSMenuItem()
        appItem.submenu = NSMenu(title: "Application")
        menu.addItem(appItem)
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        let owner = NSMenuItem()
        owner.submenu = edit
        menu.addItem(owner)
        NSApp.mainMenu = menu
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        try! await Task.sleep(nanoseconds: 200_000_000)
        require(window.isVisible)
        require(window.makeFirstResponder(kind == "field" ? field : view))
        let editor = kind == "field" ? field.currentEditor() as? NSTextView : view
        guard let editor else {
            require(false)
            return
        }
        editor.smartInsertDeleteEnabled = false
        editor.isAutomaticTextReplacementEnabled = false
        editor.allowsUndo = false
        let prefix = "☀︎👋 "
        let suffix = " △"
        let replacement = "old"
        let selected = NSRange(location: prefix.utf16.count, length: replacement.utf16.count)
        let board = NSPasteboard.general
        var completed = 0
        var rejected = 0
        for (index, expected) in samples.enumerated() {
            if kind == "field" && expected.contains("\n") { continue }
            if fault && index != 0 { break }
            view.expectedField = prefix + expected + suffix
            editor.string = prefix + replacement + suffix
            editor.setSelectedRange(selected)
            let start = PasteReadback(
                selection: editor.selectedRange(), count: editor.string.utf16.count)!
            let original = "sentinel-" + String(index)
            board.clearContents()
            require(board.setString(original, forType: .string))
            let initialCount = board.changeCount
            // Run the shipping writer in another process. Its exit forces
            // the receiver to rely on actual pasteboard representations.
            let publisher = CommandLine.arguments[2]
            let mode = native ? "keys" : "publish"
            let receiver = String(ProcessInfo.processInfo.processIdentifier)
            let status = await Task.detached {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: publisher)
                process.arguments = [mode, String(index), receiver]
                do { try process.run() } catch { return Int32(-1) }
                process.waitUntilExit()
                return process.terminationStatus
            }.value
            if send {
                window.display()
                CATransaction.flush()
                let exact = editor.string.utf8.elementsEqual(view.expectedField.utf8)
                print(
                    "LAB paste.target",
                    [
                        view.posts, view.returns, exact ? 1 : 0, view.readMS, view.sendMS,
                        view.correctWhenSent ? 1 : 0,
                    ])
                fflush(stdout)
            }
            if queued {
                // Let even an incorrect early exit show the independent paste result.
                try! await Task.sleep(nanoseconds: 1_250_000_000)
                window.display()
                CATransaction.flush()
                let count = Self.mode == "burst" ? 2 : 1
                let wanted = expected + (count == 2 ? samples[1] : "")
                let exact = editor.string.utf8.elementsEqual((prefix + wanted + suffix).utf8)
                let final = rollback ? original : samples[count - 1]
                let restored =
                    board.string(forType: .string)?.utf8.elementsEqual(final.utf8) == true
                let stale = editor.string.contains(original)
                print(
                    "LAB paste.queued",
                    [
                        count, view.posts, view.returns, exact ? 1 : 0, restored ? 1 : 0,
                        stale ? 1 : 0,
                    ])
                fflush(stdout)
                require(view.posts == count && view.returns == 0 && exact && restored && !stale)
                require(status == 0 && window.isVisible && editor.window === window)
                return
            }
            require(status == 0 && board.changeCount != initialCount)
            let sent = board.changeCount
            let boardText = native ? original : expected
            require(board.string(forType: .string)?.utf8.elementsEqual(boardText.utf8) == true)
            func observes(_ candidate: String) -> Bool {
                let after = PasteReadback(
                    selection: editor.selectedRange(), count: editor.string.utf16.count)
                return start.observes(candidate, after: after) { range in
                    (editor.string as NSString).substring(with: range)
                }
            }
            // Refused action, stale target and same-length corrupt text must
            // never count as a successful paste.
            if !native {
                require(!observes(expected))
                rejected += 1
                require(NSApp.sendAction(#selector(NSText.paste(_:)), to: editor, from: nil))
            }
            window.display()
            CATransaction.flush()
            require(window.isVisible && editor.window === window && board.changeCount == sent)
            if fault {
                require(view.posts == 1)
                if send {
                    print(
                        "LAB paste.return",
                        "[\(view.posts),\(view.returns),\(view.correctWhenSent ? 1:0)]")
                    fflush(stdout)
                    let shouldSend = ["normal", "late", "later"].contains(Self.mode)
                    require(view.returns == (shouldSend ? 1 : 0))
                    require(view.correctWhenSent == shouldSend)
                }
                if ["drop", "corrupt"].contains(Self.mode) {
                    let replacementText =
                        Self.mode == "drop"
                        ? replacement : String(repeating: "x", count: expected.utf16.count)
                    require(
                        editor.string.utf8.elementsEqual((prefix + replacementText + suffix).utf8))
                    require(!observes(expected))
                    print("LAB paste." + Self.mode, 1)
                    fflush(stdout)
                    return
                }
            }
            require(editor.string.utf8.elementsEqual((prefix + expected + suffix).utf8))
            require(observes(expected))
            require(!observes(String(repeating: "x", count: expected.utf16.count)))
            editor.setSelectedRange(NSRange(location: 0, length: 0))
            require(!observes(expected))
            rejected += 2
            completed += 1
        }
        print("LAB paste." + (native ? "keys" : "") + kind, "[\(completed),\(rejected)]")
        print("LAB paste.trusted", AXIsProcessTrusted() ? 1 : 0)
        fflush(stdout)
    }
}
