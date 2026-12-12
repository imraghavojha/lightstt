import AppKit
import ApplicationServices
import LightTTSRuntime
import QuartzCore

/// Real pasteboard and native text controls on a disposable, unsigned guest.
/// No global keyboard events, permission prompts, network or real user input.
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

    static func main() {
        let env = ProcessInfo.processInfo.environment
        require(env["GITHUB_ACTIONS"] == "true" && env["RUNNER_ENVIRONMENT"] == "github-hosted")
        let kind = CommandLine.arguments[1]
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
        let view = NSTextView(frame: root.bounds)
        view.isRichText = kind == "rich"
        if kind == "field" { root.addSubview(field) } else { root.addSubview(view) }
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
            editor.string = prefix + replacement + suffix
            editor.setSelectedRange(selected)
            let start = PasteReadback(
                selection: editor.selectedRange(), count: editor.string.utf16.count)!
            let initialCount = board.changeCount
            // Run the shipping writer in another process. Its exit forces
            // the receiver to rely on actual pasteboard representations.
            let publisher = CommandLine.arguments[2]
            let status = await Task.detached {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: publisher)
                process.arguments = ["publish", String(index)]
                do { try process.run() } catch { return Int32(-1) }
                process.waitUntilExit()
                return process.terminationStatus
            }.value
            require(status == 0 && board.changeCount != initialCount)
            let sent = board.changeCount
            require(board.string(forType: .string)?.utf8.elementsEqual(expected.utf8) == true)
            func observes(_ candidate: String) -> Bool {
                let after = PasteReadback(
                    selection: editor.selectedRange(), count: editor.string.utf16.count)
                return start.observes(candidate, after: after) { range in
                    (editor.string as NSString).substring(with: range)
                }
            }
            // Refused action, stale target and same-length corrupt text must
            // never count as a successful paste.
            require(!observes(expected))
            rejected += 1
            require(NSApp.sendAction(#selector(NSText.paste(_:)), to: editor, from: nil))
            window.display()
            CATransaction.flush()
            require(window.isVisible && editor.window === window && board.changeCount == sent)
            require(editor.string.utf8.elementsEqual((prefix + expected + suffix).utf8))
            require(observes(expected))
            require(!observes(String(repeating: "x", count: expected.utf16.count)))
            editor.setSelectedRange(NSRange(location: 0, length: 0))
            require(!observes(expected))
            rejected += 2
            completed += 1
        }
        print("LAB paste." + kind, "[\(completed),\(rejected)]")
        print("LAB paste.trusted", AXIsProcessTrusted() ? 1 : 0)
        fflush(stdout)
    }
}
