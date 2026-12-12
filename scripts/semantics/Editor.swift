import AppKit
import ApplicationServices
import QuartzCore

// Two disposable test processes only. Compare the actual delegate, text and
// undo behavior of three public edit paths using the same synthetic inputs.
@MainActor private final class Editor: NSTextView {
    var attempts = 0
    var accepted = 0
    var pastes = 0
    var reject = false
    var at: UInt64 = 0

    override func shouldChangeText(in affectedCharRange: NSRange, replacementString: String?)
        -> Bool
    {
        attempts += 1
        return !reject
            && super.shouldChangeText(in: affectedCharRange, replacementString: replacementString)
    }
    override func paste(_ sender: Any?) {
        pastes += 1
        super.paste(sender)
    }
    override func didChangeText() {
        super.didChangeText()
        accepted += 1
        window?.display()
        CATransaction.flush()
        at = DispatchTime.now().uptimeNanoseconds
    }
}

@main @MainActor enum Semantics {
    static let recipient = "test.lighttts.editproof"
    static let previous = "prefix OLD suffix"
    static let texts = [
        "Local speech", "e\u{301} 𝄞 🧑‍💻", "One.\nTwo!\n三", String(repeating: "xx中文🙂", count: 200),
    ]
    static func input(_ code: Int) -> String { texts[code % 4] }
    static func answer(_ event: String, _ value: Int) {
        print(event, value)
        fflush(stdout)
    }
    static func write(_ pid: pid_t, _ code: Int) {
        let text = input(code)
        let action = (code / 16) % 3
        let target = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(target, 0.5)
        var object: CFTypeRef?
        precondition(
            AXUIElementCopyAttributeValue(target, kAXFocusedUIElementAttribute as CFString, &object)
                == .success)
        let element = object as! AXUIElement
        var process: pid_t = 0
        precondition(AXUIElementGetPid(element, &process) == .success && process == pid)
        precondition(NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == recipient)
        precondition(AXIsProcessTrusted() && CGPreflightPostEventAccess())
        precondition(NSWorkspace.shared.frontmostApplication?.processIdentifier == pid)
        var allowed = DarwinBoolean(false)
        let settable =
            AXUIElementIsAttributeSettable(element, kAXSelectedTextAttribute as CFString, &allowed)
            == .success && allowed.boolValue
        let begin = DispatchTime.now().uptimeNanoseconds
        var ok = true
        if action == 1 {
            AXUIElementSetMessagingTimeout(element, 0.5)
            ok =
                settable
                && AXUIElementSetAttributeValue(
                    element, kAXSelectedTextAttribute as CFString, text as CFString) == .success
        } else {
            if action == 0 {
                NSPasteboard.general.clearContents()
                precondition(NSPasteboard.general.setString(text, forType: .string))
            }
            for down in [true, false] {
                let event = CGEvent(
                    keyboardEventSource: nil, virtualKey: action == 0 ? 9 : 0, keyDown: down)!
                if action == 0 {
                    event.flags = .maskCommand
                } else {
                    event.flags = []
                    Array(text.utf16).withUnsafeBufferPointer { buffer in
                        event.keyboardSetUnicodeString(
                            stringLength: buffer.count, unicodeString: buffer.baseAddress!)
                    }
                }
                event.postToPid(pid)
            }
        }
        answer("began", Int(begin))
        answer("submitted", (settable ? 2 : 0) + (ok ? 1 : 0))
    }

    static func main() {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        precondition(ProcessInfo.processInfo.environment["EDIT_GUEST"] == "VirtualMac")
        let editor = Bundle.main.bundleIdentifier == recipient
        let app = NSApplication.shared
        app.setActivationPolicy(editor ? .regular : .accessory)
        let w = NSWindow(
            contentRect: NSRect(x: 110, y: 70, width: 740, height: 620), styleMask: .titled,
            backing: .buffered, defer: false)
        let view = Editor(frame: w.contentView!.bounds)
        if editor {
            w.contentView = view
            view.allowsUndo = true
            view.smartInsertDeleteEnabled = false
            view.isAutomaticTextReplacementEnabled = false
            view.isAutomaticLinkDetectionEnabled = false
            let menu = NSMenu()
            let file = NSMenuItem()
            file.submenu = NSMenu(title: "App")
            menu.addItem(file)
            let edit = NSMenu(title: "Edit")
            edit.addItem(
                withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
            let owner = NSMenuItem()
            owner.submenu = edit
            menu.addItem(owner)
            app.mainMenu = menu
        }
        DispatchQueue.main.async {
            FileHandle.standardInput.readabilityHandler = { channel in
                let bytes = channel.availableData
                guard bytes.count == 1 else { exit(3) }
                Task { @MainActor in
                    let code = Int(bytes[0])
                    if code == 255 { exit(0) }
                    if !editor {
                        write(pid_t(CommandLine.arguments[1])!, code)
                        return
                    }
                    if code < 128 {
                        NSApp.activate(ignoringOtherApps: true)
                        w.makeKeyAndOrderFront(nil)
                        precondition(w.makeFirstResponder(view))
                        view.breakUndoCoalescing()
                        view.isRichText = code & 4 != 0
                        view.string = previous
                        view.setSelectedRange(NSRange(location: 7, length: 3))
                        view.undoManager?.removeAllActions()
                        view.reject = code & 8 != 0
                        view.attempts = 0
                        view.accepted = 0
                        view.pastes = 0
                        view.at = 0
                        NSPasteboard.general.clearContents()
                        precondition(NSPasteboard.general.setString("fixture", forType: .string))
                        w.display()
                        try! await Task.sleep(nanoseconds: 80_000_000)
                        precondition(
                            w.isKeyWindow && w.isVisible && w.isOnActiveSpace
                                && w.firstResponder === view)
                        answer("ready", code)
                    } else {
                        let expected =
                            view.reject ? previous : ("prefix " + input(code) + " suffix")
                        let valid = view.string.utf8.elementsEqual(expected.utf8)
                        let point =
                            view.reject
                            ? NSRange(location: 7, length: 3)
                            : NSRange(location: 7 + input(code).utf16.count, length: 0)
                        let selection = view.selectedRange() == point
                        let count = view.accepted
                        let guarded = view.attempts
                        let paste = view.pastes
                        let stamp = Int(view.at)
                        let undo = view.undoManager!
                        let enabled = undo.canUndo
                        var recovered = !enabled
                        view.reject = false
                        if enabled {
                            undo.undo()
                            recovered = view.string == previous && undo.canRedo
                            if undo.canRedo {
                                undo.redo()
                                recovered =
                                    recovered && view.string.utf8.elementsEqual(expected.utf8)
                            }
                        }
                        answer("stamp", stamp)
                        for (i, number) in [
                            valid ? 1 : 0, selection ? 1 : 0, guarded, count, paste,
                            enabled ? 1 : 0, recovered ? 1 : 0,
                        ].enumerated() { answer("v" + String(i), number) }
                    }
                }
            }
            answer("online", Int(getpid()))
        }
        app.run()
    }
}
