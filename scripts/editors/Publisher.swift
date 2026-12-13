import AppKit
import ApplicationServices
import LightTTSRuntime

@MainActor @main enum Publisher {
    static let webBundle = "test.lighttts.webeditor"
    static let editorBundle = "com.apple.TextEdit"
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        Task { @MainActor in
            EditorInput.verify(AXIsProcessTrusted() && CGPreflightPostEventAccess())
            let args = CommandLine.arguments
            if args[1] == "web" {
                let pid = pid_t(args[2])!
                EditorInput.verify(active(pid, webBundle))
                await exercise(pid, webBundle, code: Int(args[3])!)
            } else {
                let source = URL(fileURLWithPath: args[2])
                await exerciseTextEdit(source)
            }
            exit(0)
        }
        app.run()
    }
    static func active(_ pid: pid_t, _ name: String) -> Bool {
        let app = NSWorkspace.shared.frontmostApplication
        return app?.processIdentifier == pid && app?.bundleIdentifier == name
    }
    static func read(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
        var result: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, key as CFString, &result) == .success else {
            return nil
        }
        return result
    }
    static func element(_ parent: AXUIElement, _ name: String) -> AXUIElement? {
        guard let child = read(parent, name), CFGetTypeID(child) == AXUIElementGetTypeID() else {
            return nil
        }
        return (child as! AXUIElement)
    }
    static func document(_ pid: pid_t, _ source: URL) -> AXUIElement? {
        let target = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(target, 0.5)
        guard active(pid, editorBundle) else {
            failure = 1
            return nil
        }
        guard let win = element(target, kAXFocusedWindowAttribute)
        else {
            failure = 2
            return nil
        }
        guard let path = read(win, kAXDocumentAttribute) as? String,
            let open = URL(string: path), open.isFileURL
        else {
            failure = 3
            return nil
        }
        guard open.resolvingSymlinksInPath().path == source.resolvingSymlinksInPath().path
        else {
            failure = 4
            return nil
        }
        guard let field = element(target, kAXFocusedUIElementAttribute),
            read(field, kAXRoleAttribute) as? String == "AXTextArea"
        else {
            failure = 5
            return nil
        }
        failure = 0
        return field
    }
    static var failure = 0
    static func waitForField(_ pid: pid_t, source: URL, expected: String, code: Int) async
        -> AXUIElement
    {
        let deadline = DispatchTime.now() + .seconds(2)
        var faults = [Int](repeating: 0, count: 7)
        while true {
            if let field = document(pid, source) {
                if exact(field, expected) {
                    if faults.contains(where: { $0 > 0 }) {
                        EditorInput.reply("RETRIED", [code] + faults)
                    }
                    return field
                }
                failure = 6
            }
            faults[failure] += 1
            // Never write into an unexpected document or a different application.
            if failure == 1 || failure == 4 || DispatchTime.now() >= deadline {
                EditorInput.reply("UNEXPECTED", [code] + faults)
                exit(8)
            }
            try? await Task.sleep(nanoseconds: 15_000_000)
        }
    }
    static func exact(_ field: AXUIElement, _ expected: String) -> Bool {
        guard let value = read(field, kAXValueAttribute) as? String else { return false }
        return value.utf8.elementsEqual(expected.utf8)
    }
    // Collect independent document and Undo evidence even when the app
    // failed to observe a paste. Any such failure is still fatal to the test.
    private static var failedObservations = 0
    static func exerciseTextEdit(_ source: URL) async {
        var owned: pid_t?
        for _ in 0..<120 {
            if let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier,
                let field = document(pid, source), exact(field, EditorInput.original)
            {
                owned = pid
                break
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
        guard let pid = owned else {
            let active = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
            EditorInput.reply("NOEDITOR", [active == editorBundle ? 1 : 0])
            exit(3)
        }
        for code in 0..<4 {
            let field = await waitForField(
                pid, source: source, expected: EditorInput.original, code: 3 * code)
            EditorInput.verify(exact(field, EditorInput.original))
            var selection = CFRange(location: 6, length: 3)
            let cursor = AXValueCreate(.cfRange, &selection)!
            EditorInput.verify(
                AXUIElementSetAttributeValue(
                    field, kAXSelectedTextRangeAttribute as CFString, cursor) == .success)
            EditorInput.verify(read(field, kAXSelectedTextAttribute) as? String == "OLD")
            await exercise(pid, editorBundle, code: code)
            let changed = await waitForField(
                pid, source: source, expected: "start " + EditorInput.payload(code) + " end",
                code: 3 * code + 1)
            EditorInput.verify(exact(changed, "start " + EditorInput.payload(code) + " end"))
            // One undo must reverse exactly the single paste, preserving both neighbors.
            EditorInput.verify(active(pid, editorBundle) && document(pid, source) != nil)
            for down in [true, false] {
                let key = CGEvent(keyboardEventSource: nil, virtualKey: 6, keyDown: down)!
                key.flags = .maskCommand
                key.postToPid(pid)
            }
            for _ in 0..<200 {
                if exact(changed, EditorInput.original) { break }
                try? await Task.sleep(nanoseconds: 10_000_000)
            }
            EditorInput.verify(exact(changed, EditorInput.original))
            _ = await waitForField(
                pid, source: source, expected: EditorInput.original, code: 3 * code + 2)
            EditorInput.reply("UNDO", [code, 1])
        }
        EditorInput.verify(active(pid, editorBundle) && document(pid, source) != nil)
        EditorInput.verify(NSRunningApplication(processIdentifier: pid)?.terminate() == true)
        EditorInput.verify(failedObservations == 0)
    }
    static func exercise(_ pid: pid_t, _ bundle: String, code: Int) async {
        let board = NSPasteboard.general
        board.clearContents()
        let sentinel = "unmodified-" + String(code)
        EditorInput.verify(board.setString(sentinel, forType: .string))
        let original = board.changeCount
        let challenge = bundle == webBundle && CommandLine.arguments.contains("--challenge")
        if challenge {
            var arguments = UserDefaults.standard.volatileDomain(
                forName: UserDefaults.argumentDomain)
            arguments["sendOnShift"] = true
            UserDefaults.standard.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
        }
        let service = makeNativeInsertionService()
        let initial = service.captureAtStop()
        let ticket =
            challenge
            ? FocusTicket(shiftHeldAtStop: true, receipt: initial.receipt) {
                await initial.result()
            }
            : initial
        let captured = await ticket.result()
        var writes = 0
        ticket.receipt.onSubmit = { writes += 1 }
        let text = EditorInput.payload(code)
        let outcome = await service.deliver(text, to: ticket, autoPaste: true) {
            active(pid, bundle)
        }
        let duplicate = await service.deliver(text, to: ticket, autoPaste: true) {
            active(pid, bundle)
        }
        let observed = await ticket.receipt.observedPaste()
        await ClipboardSession.shared.finish()
        let restored = board.changeCount != original && board.string(forType: .string) == sentinel
        let events =
            (try! JSONSerialization.jsonObject(with: Diagnostics.shared.export()) as! [String: Any])[
                "events"] as! [[String: Any]]
        func count(_ key: String) -> Int { events.filter { $0["event"] as? String == key }.count }
        let editable = captured.disposition == .editable
        EditorInput.reply(
            "EVIDENCE",
            [
                code, editable ? 1 : 0, outcome.delivery == .posted ? 1 : 0, writes,
                duplicate.delivery == .skipped ? 1 : 0, observed ? 1 : 0, restored ? 1 : 0,
                count("pastePosted"), count("pasteObserved"), count("pasteUnconfirmed"),
                count("clipboardRestored"),
            ])
        EditorInput.verify(active(pid, bundle))
        EditorInput.verify(
            outcome.delivery == .posted && duplicate.delivery == .skipped && writes == 1)
        EditorInput.verify(restored && ticket.receipt.submitted)
        if challenge {
            EditorInput.reply("SAFETY", [code, count("returnPosted"), count("returnWithheld")])
            EditorInput.verify(
                !observed && count("returnPosted") == 0 && count("returnWithheld") == 1)
        }
        if code >= 12 { EditorInput.verify(!observed) }
        if bundle == editorBundle && !(editable && observed) { failedObservations += 1 }
    }
}
