import AppKit
import WebKit

/// Own the entire web page. No requests, external scripts or saved profiles.
@MainActor @main enum ScriptEditor {
    static func main() {
        let app = NSApplication.shared
        let menu = NSMenu()
        let first = NSMenuItem()
        first.submenu = NSMenu()
        menu.addItem(first)
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        let item = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        item.submenu = edit
        menu.addItem(item)
        app.mainMenu = menu
        app.setActivationPolicy(.regular)
        Task { @MainActor in
            do { try await run() } catch { EditorInput.verify(false) }
        }
        app.run()
    }
    static func run() async throws {
        let frame = NSRect(x: 100, y: 80, width: 720, height: 428)
        let w = NSWindow(
            contentRect: frame, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let web = WKWebView(frame: frame, configuration: config)
        w.contentView = web
        w.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        let html = try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
        web.loadHTMLString(html, baseURL: nil)
        for _ in 0..<200 {
            try await Task.sleep(nanoseconds: 50_000_000)
            if !web.isLoading && w.isKeyWindow {
                let state = try await web.evaluateJavaScript("document.readyState")
                if state as? String == "complete" { break }
            }
        }
        EditorInput.verify(w.isKeyWindow && !web.isLoading)
        EditorInput.reply("ONLINE", [Int(getpid())])
        while let line = await Task.detached(operation: { readLine() }).value, let code = Int(line)
        {
            if code == -1 { exit(0) }
            if code < 100 {
                let data = try JSONEncoder().encode(EditorInput.payload(code))
                let input = String(decoding: data, as: UTF8.self)
                w.makeKeyAndOrderFront(nil)
                NSApp.activate(ignoringOtherApps: true)
                w.makeFirstResponder(web)
                let active = try await web.evaluateJavaScript("prepare(\(code),\(input))")
                EditorInput.verify(active as? Bool == true)
                try await Task.sleep(nanoseconds: 220_000_000)
                EditorInput.verify(
                    NSWorkspace.shared.frontmostApplication?.processIdentifier == getpid())
                EditorInput.reply("READY", [code])
            } else {
                let raw = try await web.evaluateJavaScript("readback()")
                let facts = try JSONDecoder().decode([Int].self, from: Data((raw as! String).utf8))
                w.display()
                CATransaction.flush()
                EditorInput.reply("RESULT", facts)
            }
        }
        exit(3)
    }
}
