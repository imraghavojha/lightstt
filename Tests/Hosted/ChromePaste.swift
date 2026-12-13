import AppKit
import LightTTSRuntime

/// Run only in a disposable VM. The HTML page acknowledges exactly one paste
/// through its title, independently of the application's delivery status.
@main @MainActor
enum ChromePaste {
    static func main() {
        let application = NSApplication.shared
        application.setActivationPolicy(.prohibited)
        Task { @MainActor in
            do { try await run() } catch { exit(7) }
            exit(0)
        }
        application.run()
    }

    static func run() async throws {
        guard ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted",
            AXIsProcessTrusted(), CGPreflightPostEventAccess(),
            let pid = pid_t(CommandLine.arguments[1])
        else { exit(2) }
        let app = AXUIElementCreateApplication(pid)
        func read(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
            var value: CFTypeRef?
            _ = AXUIElementCopyAttributeValue(element, key as CFString, &value)
            return value
        }
        func title() -> String {
            guard let window = read(app, kAXFocusedWindowAttribute),
                CFGetTypeID(window) == AXUIElementGetTypeID()
            else { return "" }
            return read(window as! AXUIElement, kAXTitleAttribute) as? String ?? ""
        }
        func active() -> Bool {
            NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
        }
        let deadline = DispatchTime.now() + .seconds(20)
        while !active() || !title().hasPrefix("LightTTS local paste check") {
            guard DispatchTime.now() < deadline else { exit(3) }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        // A window title alone does not establish focus in the web page.
        // Wait for the editor, as opposed to the first-run UI or address bar.
        func editorFocused() -> Bool {
            _ = read(app, kAXRoleAttribute)
            guard let field = read(app, kAXFocusedUIElementAttribute),
                CFGetTypeID(field) == AXUIElementGetTypeID()
            else { return false }
            return read(field as! AXUIElement, kAXRoleAttribute) as? String == "AXTextArea"
        }
        while !editorFocused() {
            guard DispatchTime.now() < deadline else { exit(8) }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        guard active(), title().hasPrefix("LightTTS local paste check") else { exit(9) }
        // Allow a fresh browser profile to finish its startup work before the take.
        try await Task.sleep(nanoseconds: 2_000_000_000)
        guard active(), editorFocused() else { exit(9) }
        let board = NSPasteboard.general
        board.clearContents()
        precondition(board.setString("original", forType: .string))
        let service = makeNativeInsertionService()
        let ticket = service.captureAtStop()
        try await Task.sleep(nanoseconds: 350_000_000)
        let outcome = await service.deliver("LightTTS paste check", to: ticket, autoPaste: true) {
            active()
        }
        // Key delivery, the DOM input event, and Chrome publishing its new
        // window title can all happen at different times. Never resend.
        let acknowledgement = DispatchTime.now() + .seconds(3)
        while active(), !title().hasPrefix("PASS"), DispatchTime.now() < acknowledgement {
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        await ClipboardSession.shared.finish()
        print("Chrome delivery", outcome.delivery, outcome.warning ?? "")
        print(
            "active", active(), "received", title().hasPrefix("PASS"),
            "restored", board.string(forType: .string) == "original")
        guard outcome.delivery == .posted, outcome.warning == nil else { exit(4) }
        guard active(), title().hasPrefix("PASS") else { exit(5) }
        guard board.string(forType: .string) == "original" else { exit(6) }
        print("PASS Chrome contenteditable received exactly one paste and clipboard restored")
    }
}
