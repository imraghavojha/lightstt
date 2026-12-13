import AppKit
import SwiftUI

enum SettingsWindowSizing {
    static let minimum = NSSize(width: 750, height: 508)
    static func clamped(_ size: NSSize) -> NSSize {
        NSSize(width: max(minimum.width, size.width), height: max(minimum.height, size.height))
    }

    /// Retain the user's placement in memory. Move back onto the preferred
    /// display if a monitor was removed while Settings was closed.
    static func frame(reopening previous: NSRect?, visible: [NSRect], preferred: NSRect) -> NSRect {
        if let previous, visible.contains(where: { $0.contains(previous) }) { return previous }
        let wanted = previous.map { clamped($0.size) } ?? minimum
        let width = min(wanted.width, preferred.width)
        let height = min(wanted.height, preferred.height)
        return NSRect(
            x: preferred.midX - width / 2, y: preferred.midY - height / 2, width: width,
            height: height)
    }
}

/// Only the Settings window owns a SwiftUI host. Keeping either object after
/// a close also retains observation state from previously visited controls.
@MainActor final class SettingsWindowPresenter: NSObject, NSWindowDelegate {
    private let controller: AppController
    private var lastFrame: NSRect?
    private var beforeFullScreen: NSRect?
    private var window: NSWindow?
    private var host: NSHostingView<AnyView>?
    private var root: AnyView { AnyView(SettingsView(controller: controller).ignoresSafeArea()) }

    init(controller: AppController) {
        self.controller = controller
        super.init()
        let center = NotificationCenter.default
        center.addObserver(
            self, selector: #selector(didHide), name: NSApplication.didHideNotification,
            object: NSApp)
        center.addObserver(
            self, selector: #selector(didUnhide), name: NSApplication.didUnhideNotification,
            object: NSApp)
    }

    func present() {
        UITrace.begin("settings-window")
        defer { UITrace.end("settings-window") }
        // AppKit can leave a visible window in the key-window slot with no
        // actual first key focus if activation precedes an in-flight unhide.
        // Only an explicit Settings command should activate this accessory.
        if NSApp.isHidden { NSApp.unhideWithoutActivation() }
        NSApp.activate(ignoringOtherApps: true)
        if let window {
            if !window.isVisible || window.isMiniaturized { host?.rootView = root }
            if window.isMiniaturized { window.deminiaturize(nil) }
            window.makeKeyAndOrderFront(nil)
            repairKeyIfNeeded(window)
            return
        }
        let screens = NSScreen.screens
        let preferred = screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        let initial = NSRect(origin: .zero, size: SettingsWindowSizing.minimum)
        let frame = SettingsWindowSizing.frame(
            reopening: lastFrame,
            visible: screens.map(\.visibleFrame), preferred: preferred?.visibleFrame ?? initial)
        let w = NSWindow(
            contentRect: frame,
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        w.minSize = SettingsWindowSizing.minimum
        w.title = "LightTTS"
        w.titleVisibility = .hidden
        w.titlebarAppearsTransparent = true
        w.isReleasedWhenClosed = false
        w.delegate = self
        let view = NSHostingView(rootView: root)
        view.sizingOptions = []
        window = w
        host = view
        w.contentView = view
        if w.frame != frame { w.setFrame(frame, display: false) }
        w.makeKeyAndOrderFront(nil)
        DispatchQueue.main.async { [weak w] in
            guard let w, w.isVisible else { return }
            for (button, x) in [
                (NSWindow.ButtonType.closeButton, 20.0), (.miniaturizeButton, 43.0),
                (.zoomButton, 66.0),
            ] {
                if let control = w.standardWindowButton(button) {
                    let shift = control.superview?.isFlipped == true ? 5.0 : -5.0
                    control.setFrameOrigin(NSPoint(x: x, y: 3 + shift))
                }
            }
        }
    }

    /// A hide immediately followed by Show Settings can leave the window
    /// named as key by the application while the window itself has no key
    /// focus. AppKit then ignores a second makeKeyAndOrderFront. Reorder
    /// only that inconsistent, foreground window, once, on the next turn.
    private func repairKeyIfNeeded(_ requested: NSWindow) {
        guard !requested.isKeyWindow else { return }
        DispatchQueue.main.async { [weak self, weak requested] in
            guard let requested, requested === self?.window,
                !requested.isKeyWindow, NSApp.keyWindow === requested,
                NSApp.isActive, !NSApp.isHidden, requested.isVisible,
                !requested.isMiniaturized, requested.attachedSheet == nil,
                NSWorkspace.shared.frontmostApplication?.processIdentifier == getpid()
            else { return }
            requested.orderOut(nil)
            requested.makeKeyAndOrderFront(nil)
        }
    }

    @objc private func didHide() { host?.rootView = AnyView(EmptyView()) }
    @objc private func didUnhide() {
        if let window, !window.isMiniaturized { host?.rootView = root }
    }

    func windowWillResize(_ sender: NSWindow, to frameSize: NSSize) -> NSSize {
        SettingsWindowSizing.clamped(frameSize)
    }

    func windowWillClose(_ notification: Notification) {
        guard let w = window, notification.object as? NSWindow === w else { return }
        lastFrame = beforeFullScreen ?? w.frame
        beforeFullScreen = nil
        w.delegate = nil
        window = nil
        host = nil
        w.contentView = nil
        // AppKit is still unwinding performClose. Do not carry a retired
        // delegate or view into a window reopened on that same event.
        DispatchQueue.main.async { withExtendedLifetime(w) {} }
    }

    func windowWillEnterFullScreen(_ notification: Notification) {
        beforeFullScreen = window?.frame
    }

    func windowDidExitFullScreen(_ notification: Notification) { beforeFullScreen = nil }
    func windowDidFailToEnterFullScreen(_ window: NSWindow) { beforeFullScreen = nil }
    func windowDidMiniaturize(_ notification: Notification) { didHide() }
    func windowDidDeminiaturize(_ notification: Notification) { host?.rootView = root }
}

#if LIGHTTTS_EXERCISE
    extension SettingsWindowPresenter {
        var exerciseWindow: NSWindow? { window }
    }
#endif
