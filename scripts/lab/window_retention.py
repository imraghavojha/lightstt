"""Separate window and host ownership. Only modify the synthetic application copy."""

import sys
from pathlib import Path

root = Path(sys.argv[1]) / "source/Sources/LightTTS"
assert root.resolve() != Path("Sources/LightTTS").resolve()


def change(path, old, new):
    path = root / path
    text = path.read_text()
    assert text.count(old) == 1, old
    path.write_text(text.replace(old, new))


menu = "Views/MenuBar/MenuBarController.swift"
change(
    menu,
    "    private var window: NSWindow?",
    """    private var remembered: NSRect?
    private var window: NSWindow?""",
)
change(
    menu,
    "if !window.isVisible || window.isMiniaturized { settingsHost?.rootView = settingsRoot }",
    """if settingsHost == nil {
                let host = NSHostingView(rootView: settingsRoot)
                host.sizingOptions = []
                settingsHost = host
                window.contentView = host
            } else if !window.isVisible || window.isMiniaturized {
                settingsHost?.rootView = settingsRoot
            }""",
)
change(
    menu,
    """            window = w
            let host = NSHostingView(rootView: settingsRoot)""",
    """            window = w
            let host: NSHostingView<AnyView>
            if let reused = settingsHost {
                reused.rootView = settingsRoot
                host = reused
            } else {
                host = NSHostingView(rootView: settingsRoot)
            }""",
)
change(
    menu,
    "if let frame = screen?.visibleFrame {",
    """if let remembered, NSScreen.screens.contains(where: { $0.visibleFrame.contains(remembered) }) {
                w.setFrame(remembered, display:false)
            } else if let frame = screen?.visibleFrame {""",
)
change(
    menu,
    """    func windowWillClose(_ notification: Notification) { settingsHost?.rootView = AnyView(EmptyView()) }""",
    """    func windowWillClose(_ notification: Notification) {
        guard let w = window, notification.object as? NSWindow === w else { return }
        settingsHost?.rootView = AnyView(EmptyView())
        let policy = PageRetention.policy
        guard policy != 0 else { return }
        remembered = w.frame
        w.contentView = nil
        if policy & 1 != 0 { settingsHost = nil }
        if policy & 2 != 0 {
            w.delegate = nil
            window = nil
            DispatchQueue.main.async { withExtendedLifetime(w) {} }
        }
    }""",
)
change(
    menu,
    "    func releaseProbe() {",
    """    func releaseProbe() {
        remembered = nil""",
)
change(
    "PageRetention.swift",
    "    static func content",
    "    static var policy = 0\n    static func content",
)
change(
    "PageRetention.swift",
    """        for phase in [0, 1, 2, 3, 4, 5, 1, 0] {
            let retire = phase >= 4
            let clickRows = phase % 2 == 1""",
    """        for phase in [0, 1, 2, 3, 3, 2, 1, 0] {
            policy = phase
            let clickRows = true
            var saved: NSRect?""",
)
change("PageRetention.swift", "if i == 1 || phase >= 2 {", "do {")
change("PageRetention.swift", "if i == 30 || phase >= 2 {", "do {")
change(
    "PageRetention.swift",
    "if retire || i == 30 { menu.releaseProbe() }",
    "if i == 30 { menu.releaseProbe() }",
)
change(
    "PageRetention.swift",
    "require(w.isVisible && w.contentView != nil, 1)",
    """require(w.isVisible && w.contentView != nil, 1)
                require(w.isKeyWindow && w.standardWindowButton(.closeButton)?.isEnabled == true, 31)
                require(w.standardWindowButton(.miniaturizeButton)?.isEnabled == true, 32)
                if let saved {
                    require(w.frame == saved, 33)
                } else {
                    let requested = w.frame.insetBy(dx:-15,dy:-9).offsetBy(dx:7,dy:4)
                    w.setFrame(requested, display:true)
                    saved = w.frame
                    await pause(95)
                }
                w.selectNextKeyView(nil)
                require(w.firstResponder != nil, 34)""",
)
p = root / "PageRetention.swift"
# Aggregate reopen times separately, preserve all per-transition assertions.
change(
    "PageRetention.swift",
    "                    snapshot()",
    """                    print("TIMES",phase,i,reopen.map(String.init).joined(separator:" "))
                    snapshot()""",
)
