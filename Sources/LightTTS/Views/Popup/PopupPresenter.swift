import AppKit
import LightTTSRuntime

@MainActor final class PopupPresenter: NSObject {
    private var panel: RecordingPanel?
    private var hud: RecordingHUDView?
    private var panelHide: DispatchWorkItem?
    private var presentation: UInt64 = 0
    var cancel: (() -> Void)?
    var redisplay: (() -> Void)?
    var visible: Bool { panel?.isVisible == true && panelHide == nil }
    var transparent: Bool {
        panel?.isOpaque == false && panel?.contentView?.layer?.isOpaque == false
    }
    var joinsSpaces: Bool {
        panel?.collectionBehavior.contains([.canJoinAllSpaces, .fullScreenAuxiliary]) == true
    }

    @objc private func spaceChanged() {
        guard visible else { return }
        Diagnostics.shared.record(.spaceChanged)
        redisplay?()
        if visible {
            panel?.orderFrontRegardless()
            Diagnostics.shared.trace(.popupRepositioned)
            Diagnostics.shared.trace(
                panel?.isVisible == true && panel?.isOnActiveSpace == true
                    ? .popupVisible : .popupNotVisible)
        }
    }

    func setLevel(_ value: Float) {
        if visible { hud?.setLevel(value) }
    }
    func setSignal(_ signal: InputHealth.Signal) { hud?.setSignal(signal) }

    func hide(animated: Bool = false) {
        presentation &+= 1
        panelHide?.cancel()
        panelHide = nil
        guard panel?.isVisible == true else { return }
        if animated, case .island = hud?.style {
            let current = presentation
            hud?.apply(state: "idle", message: "", copied: false, appearing: false)
            let work = DispatchWorkItem { [weak self] in
                guard let self, current == self.presentation else { return }
                self.hide()
            }
            panelHide = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
        } else {
            panel?.orderOut(nil)
            hud?.didHide()
            Diagnostics.shared.record(.popupHidden)
        }
    }

    func resetPosition() {
        UserDefaults.standard.removeObject(forKey: RecordingPanelPlacement.key)
        if let p = panel, p.isVisible, hud?.style == .mini,
            let origin = RecordingPanelPlacement.origin(for: p.frame.size)
        {
            p.setFrameOrigin(origin)
        }
    }
    private func preparePanel() {
        if panel == nil {
            let p = RecordingPanel(
                contentRect: NSRect(x: 0, y: 0, width: 400, height: 160),
                styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: true)
            p.isFloatingPanel = true
            p.hidesOnDeactivate = false
            p.level = NSWindow.Level(rawValue: 27)
            p.collectionBehavior = [
                .canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle,
            ]
            p.backgroundColor = .clear
            p.isOpaque = false
            p.hasShadow = false
            // AppKit otherwise animates panel ordering for ~0.5 s, so a cancelled popup lingers.
            p.animationBehavior = .none
            p.onMoved = { center in RecordingPanelPlacement.save(center: center) }
            let view = RecordingHUDView(frame: NSRect(x: 0, y: 0, width: 400, height: 160))
            view.autoresizingMask = [.width, .height]
            view.onCancel = { [weak self] in self?.cancel?() }
            p.contentView = view
            panel = p
            hud = view
            NSWorkspace.shared.notificationCenter.addObserver(
                self, selector: #selector(spaceChanged),
                name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
            NotificationCenter.default.addObserver(
                self, selector: #selector(spaceChanged),
                name: NSApplication.didChangeScreenParametersNotification, object: nil)
        }
    }
    // Both the delivery state and the copy flag can change. Render only
    // the complete transition. Restart the same appearance animation,
    // preserving the window's Space, drag position and ordering.
    private var confirming = false
    func presentConfirmation(_ present: () -> Void) {
        confirming = true
        defer { confirming = false }
        present()
    }

    func refresh(state: String, message: String, copiedToClipboard: Bool) {
        // hide() owns the Island collapse. A Mini about to be ordered out needs no new layout.
        guard !confirming, state != "idle", visible, let hud else { return }
        hud.apply(state: state, message: message, copied: copiedToClipboard, appearing: false)
    }
    func show(state: String, message: String, copiedToClipboard: Bool) {
        guard state != "idle" else {
            hide()
            return
        }
        let style = UserDefaults.standard.string(forKey: "recordingWindow") ?? "Mini"
        if style == "None", state != "error" {
            hide()
            return
        }
        preparePanel()
        guard let p = panel, let hud else { return }
        presentation &+= 1
        let wasHiding = panelHide != nil
        panelHide?.cancel()
        panelHide = nil
        let appearing = !p.isVisible || wasHiding || confirming
        if style == "Island", let island = IslandMetrics.current() {
            p.allowsDragging = false
            if p.frame != island.panelFrame { p.setFrame(island.panelFrame, display: false) }
            hud.setStyle(.island(island))
        } else {
            p.allowsDragging = true
            let size = NSSize(width: 400, height: 160)
            if !p.isVisible || hud.style != .mini || p.frame.size != size {
                // Only position on appearance, so a window the user is dragging stays put.
                if let origin = RecordingPanelPlacement.origin(for: size) {
                    p.setFrame(NSRect(origin: origin, size: size), display: false)
                }
            }
            hud.setStyle(.mini)
        }
        hud.apply(state: state, message: message, copied: copiedToClipboard, appearing: appearing)
        if !p.isVisible {
            Diagnostics.shared.trace(.popupRequested)
            p.alphaValue = 1
            p.orderFrontRegardless()
            Diagnostics.shared.record(.popupShown)
            if Diagnostics.shared.tracing {
                Diagnostics.shared.trace(
                    p.isVisible && p.isOnActiveSpace ? .popupVisible : .popupNotVisible)
            }
            LaunchTrace.mark("panel-ordered-front")
        }
    }
}
