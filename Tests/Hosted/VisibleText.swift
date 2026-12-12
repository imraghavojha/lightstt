import AppKit
import ApplicationServices
import QuartzCore

/// A dedicated destination for Command-V on a disposable hosted machine.
/// No permission changes, pasteboard polling for plaintext transcription,
/// fake key handling, accessibility attribute edits, screenshots or text output.
@MainActor
private final class Destination: NSTextView {
    var expected = Data()
    var sentinel = ""
    var receipt = false
    var serial = 0

    func checkFocus() {
        check(NSWorkspace.shared.frontmostApplication?.processIdentifier == getpid())
        check(window?.isVisible == true && window?.isOnActiveSpace == true)
        check(window?.occlusionState.contains(.visible) == true)
        check(window?.firstResponder === self)
    }

    func prepare() async {
        check(!receipt)
        serial += 1
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        check(window?.makeFirstResponder(self) == true)
        string = ""
        setSelectedRange(NSRange(location: 0, length: 0))
        expected = try! Data(contentsOf: URL(fileURLWithPath: "expected.bin"))
        check(!expected.isEmpty && expected.count < 16384)
        sentinel = "synthetic-" + String(serial)
        NSPasteboard.general.clearContents()
        check(NSPasteboard.general.setString(sentinel, forType: .string))
        window?.display()
        CATransaction.flush()
        try! await Task.sleep(nanoseconds: 120_000_000)
        checkFocus()
        send("ready", UInt64(serial))
    }

    override func paste(_ sender: Any?) {
        check(!receipt && !expected.isEmpty)
        receipt = true
        super.paste(sender)
        guard let manager = layoutManager, let container = textContainer else { exit(77) }
        manager.ensureLayout(for: container)
        let used = manager.usedRect(for: container)
        window?.display()
        CATransaction.flush()
        let tick = mach_absolute_time()
        checkFocus()
        check(!used.isEmpty && used.maxY <= bounds.height)
        check(expected.elementsEqual(string.utf8))
        send("visible", tick)
    }

    func verify() async {
        for _ in 0..<300 {
            if NSPasteboard.general.string(forType: .string) == sentinel { break }
            try! await Task.sleep(nanoseconds: 20_000_000)
        }
        check(receipt && expected.elementsEqual(string.utf8))
        check(NSPasteboard.general.string(forType: .string) == sentinel)
        expected = Data()
        receipt = false
        send("restored", UInt64(serial))
    }
}

private func check(_ test: Bool, line: UInt = #line) {
    if !test {
        send("fault", UInt64(line))
        exit(75)
    }
}

private func send(_ name: String, _ value: UInt64) {
    print(name, value)
    fflush(stdout)
}

@main
@MainActor
enum ReceiptApp {
    static func main() {
        let env = ProcessInfo.processInfo.environment
        check(env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["GITHUB_ACTIONS"] == "true")
        check(
            env["VIRTUAL_RUNNER"] == "yes"
                && Bundle.main.bundleIdentifier == "test.lighttts.receipts")
        check(AXIsProcessTrusted() && CGPreflightPostEventAccess())
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let window = NSWindow(
            contentRect: NSRect(x: 60, y: 120, width: 800, height: 400),
            styleMask: [.titled], backing: .buffered, defer: false)
        let view = Destination(frame: window.contentView!.bounds)
        view.isRichText = false
        view.smartInsertDeleteEnabled = false
        view.isAutomaticTextReplacementEnabled = false
        view.allowsUndo = false
        view.font = NSFont.systemFont(ofSize: 15)
        window.contentView = view
        let menu = NSMenu()
        let appItem = NSMenuItem()
        appItem.submenu = NSMenu(title: "Application")
        menu.addItem(appItem)
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        let owner = NSMenuItem()
        owner.submenu = edit
        menu.addItem(owner)
        app.mainMenu = menu
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            FileHandle.standardInput.readabilityHandler = { input in
                let bytes = input.availableData
                guard !bytes.isEmpty else { exit(76) }
                check(bytes.count == 1)
                Task { @MainActor in
                    switch bytes[0] {
                    case 80: await view.prepare()
                    case 65:
                        view.checkFocus()
                        send("armed", UInt64(view.serial))
                    case 67: await view.verify()
                    case 81:
                        check(!view.receipt && view.expected.isEmpty)
                        exit(0)
                    default: exit(78)
                    }
                }
            }
            send("online", UInt64(getpid()))
        }
        withExtendedLifetime(window) { app.run() }
    }
}
