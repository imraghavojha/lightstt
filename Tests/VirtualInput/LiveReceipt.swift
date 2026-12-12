import AVFoundation
import AppKit
import ApplicationServices
import QuartzCore

private func answer(_ name: String, _ value: UInt64) {
    print(name, value)
    fflush(stdout)
}
private func require(_ value: Bool, _ line: UInt = #line) {
    if !value {
        answer("fault", UInt64(line))
        exit(5)
    }
}

@MainActor private final class Text: NSTextView {
    var round: UInt64 = 0
    var pastes = 0
    var guardValue = ""

    func verifyFocus() {
        require(NSWorkspace.shared.frontmostApplication?.processIdentifier == getpid())
        require(window?.isOnActiveSpace == true && window?.isVisible == true)
        require(window?.occlusionState.contains(.visible) == true)
        require(window?.firstResponder === self)
    }
    func prepare() async {
        require(pastes == 0 && string.isEmpty)
        round += 1
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        require(window?.makeFirstResponder(self) == true)
        guardValue = "test-" + String(round)
        NSPasteboard.general.clearContents()
        require(NSPasteboard.general.setString(guardValue, forType: .string))
        window?.display()
        CATransaction.flush()
        try! await Task.sleep(nanoseconds: 155_000_000)
        verifyFocus()
        answer("ready", round)
    }

    override func paste(_ sender: Any?) {
        require(pastes == 0 && string.isEmpty && round > 0)
        pastes += 1
        super.paste(sender)
        guard let layoutManager, let textContainer else { exit(6) }
        layoutManager.ensureLayout(for: textContainer)
        let used = layoutManager.usedRect(for: textContainer)
        window?.display()
        CATransaction.flush()
        let tick = mach_absolute_time()
        verifyFocus()
        require(!used.isEmpty && used.maxY <= bounds.height)
        require(!string.isEmpty && string.utf8.count < 8192)
        try! Data(string.utf8).write(
            to: URL(fileURLWithPath: "receipt-\(round).bin"), options: .atomic)
        answer("visible", tick)
    }

    func finish(_ canceled: Bool) async {
        for _ in 0..<360 {
            if NSPasteboard.general.string(forType: .string) == guardValue { break }
            try! await Task.sleep(nanoseconds: 20_000_000)
        }
        try! await Task.sleep(nanoseconds: 250_000_000)
        require(NSPasteboard.general.string(forType: .string) == guardValue)
        require(pastes == (canceled ? 0 : 1) && string.isEmpty == canceled)
        verifyFocus()
        string = ""
        setSelectedRange(NSRange(location: 0, length: 0))
        pastes = 0
        answer("restored", round)
    }

    func key(_ mask: CGEventFlags, down: Bool, code: CGKeyCode = 49) {
        verifyFocus()
        let event = CGEvent(
            keyboardEventSource: CGEventSource(stateID: .hidSystemState),
            virtualKey: code, keyDown: down)!
        event.flags = mask
        event.post(tap: .cghidEventTap)
    }

    func dispatch(_ command: UInt8) async {
        switch command {
        case 80: await prepare()
        case 67, 68: await finish(command == 68)
        case 84, 88, 72, 85:
            let tick = mach_absolute_time()
            if command == 88 {
                key([], down: true, code: 53)
                try! await Task.sleep(nanoseconds: 35_000_000)
                key([], down: false, code: 53)
            } else {
                let push = command != 84
                let held: CGEventFlags = push ? [.maskAlternate, .maskShift] : [.maskAlternate]
                // Model the complete chord. Space-up alone leaves Option
                // set in the combined session and deliberately blocks paste.
                if command != 85 {
                    key(.maskAlternate, down: true, code: 58)
                    if push { key(held, down: true, code: 56) }
                    key(held, down: true)
                }
                if command == 84 { try! await Task.sleep(nanoseconds: 35_000_000) }
                if command != 72 {
                    key(held, down: false)
                    if push { key(.maskAlternate, down: false, code: 56) }
                    key([], down: false, code: 58)
                    let flags: CGEventFlags = [
                        .maskAlternate, .maskShift, .maskCommand, .maskControl,
                    ]
                    for _ in 0..<50 {
                        if CGEventSource.flagsState(.combinedSessionState).intersection(flags)
                            .isEmpty
                        {
                            break
                        }
                        try! await Task.sleep(nanoseconds: 10_000_000)
                    }
                    require(
                        CGEventSource.flagsState(.combinedSessionState).intersection(flags).isEmpty)
                }
            }
            answer("event", tick)
        case 81:
            require(pastes == 0 && string.isEmpty)
            let pid = pid_t(ProcessInfo.processInfo.environment["SPEECH_APP"]!)!
            guard let client = NSRunningApplication(processIdentifier: pid),
                client.bundleIdentifier == "com.lighttts.app", client.terminate()
            else { exit(7) }
            answer("quit", round)
            exit(0)
        default: exit(8)
        }
    }
}

@main @MainActor enum LiveReceipt {
    static func main() {
        let env = ProcessInfo.processInfo.environment
        require(env["GITHUB_ACTIONS"] == "true" && env["RUNNER_ENVIRONMENT"] == "github-hosted")
        require(
            env["VIRTUAL_RUNNER"] == "yes"
                && Bundle.main.bundleIdentifier == "test.lighttts.receipts")
        require(
            AXIsProcessTrusted() && CGPreflightPostEventAccess()
                && AVCaptureDevice.authorizationStatus(for: .audio) == .authorized)
        if CommandLine.arguments.contains("--preflight") { return }
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let window = NSWindow(
            contentRect: NSRect(x: 70, y: 120, width: 800, height: 430), styleMask: .titled,
            backing: .buffered, defer: false)
        let view = Text(frame: window.contentView!.bounds)
        view.font = NSFont.systemFont(ofSize: 15)
        view.isRichText = false
        view.smartInsertDeleteEnabled = false
        view.isAutomaticTextReplacementEnabled = false
        window.contentView = view
        let bar = NSMenu()
        let parent = NSMenuItem()
        parent.submenu = NSMenu(title: "Application")
        bar.addItem(parent)
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        let menu = NSMenuItem()
        menu.submenu = edit
        bar.addItem(menu)
        app.mainMenu = bar
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            FileHandle.standardInput.readabilityHandler = { input in
                let data = input.availableData
                require(data.count == 1)
                Task { @MainActor in await view.dispatch(data[0]) }
            }
            answer("online", UInt64(getpid()))
        }
        withExtendedLifetime(window) { app.run() }
    }
}
