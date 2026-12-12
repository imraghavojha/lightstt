import AppKit
import ApplicationServices
import Carbon.HIToolbox
import Foundation
import LightTTSRuntime

/// Accessibility calls are bounded and performed away from the UI/event-tap thread.
final class FocusTarget: @unchecked Sendable {
    private let receipt: SubmissionReceipt?
    private let pid: pid_t
    private let element: AXUIElement?
    private let window: AXUIElement?
    let shiftHeldAtStop: Bool
    let stopDisposition: FocusDisposition
    private static let cacheLock = NSLock()
    private static var enabledPIDs: Set<pid_t> = []

    private static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value
    }
    private static func focused(_ app: AXUIElement) -> AXUIElement? {
        guard let value = attribute(app, kAXFocusedUIElementAttribute), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }
    private static func isOpaque(_ app: NSRunningApplication?) -> Bool {
        let id = app?.bundleIdentifier?.lowercased() ?? ""
        let browsers = ["chrome", "chromium", "safari", "firefox", "edge", "brave", "arc", "opera", "vivaldi"]
        if browsers.contains(where: { id.contains($0) }) { return true }
        guard let url = app?.bundleURL else { return false }
        return FileManager.default.fileExists(atPath: url.appendingPathComponent("Contents/Frameworks/Electron Framework.framework").path)
    }
    private init(pid: pid_t, disposition: FocusDisposition, element: AXUIElement?, window: AXUIElement?, shiftHeld: Bool, receipt: SubmissionReceipt?) {
        self.receipt = receipt
        self.pid = pid; self.stopDisposition = disposition; self.element = element; self.window = window; self.shiftHeldAtStop = shiftHeld
    }
    static func capture(frontPID: pid_t?, shiftHeld: Bool = false, receipt: SubmissionReceipt? = nil) -> (target: FocusTarget?, secure: Bool) {
        let secure = IsSecureEventInputEnabled()
        guard let pid = frontPID else { return (nil, secure) }
        let running = NSRunningApplication(processIdentifier: pid)
        let opaque = isOpaque(running)
        let app = AXUIElementCreateApplication(pid); AXUIElementSetMessagingTimeout(app, 0.5)
        if opaque {
            cacheLock.lock()
            // Do not hold a shared lock across an IPC to an unresponsive target.
            if enabledPIDs.count >= 16 { enabledPIDs.removeAll(keepingCapacity: true) }
            let needsEnable = enabledPIDs.insert(pid).inserted
            cacheLock.unlock()
            if needsEnable, AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue) != .success {
                cacheLock.lock()
                enabledPIDs.remove(pid)
                cacheLock.unlock()
            }
        }
        let element = focused(app)
        if let element { AXUIElementSetMessagingTimeout(element, 0.25) }
        let role = element.flatMap { attribute($0, kAXRoleAttribute) as? String }
        let subrole = element.flatMap { attribute($0, kAXSubroleAttribute) as? String }
        let disposition = focusDisposition(
            role: role, subrole: subrole,
            secureInput: secure, isOwnApp: pid == ProcessInfo.processInfo.processIdentifier || running?.bundleIdentifier == Bundle.main.bundleIdentifier,
            isFinder: running?.bundleIdentifier == "com.apple.finder", isOpaqueApp: opaque)
        let window = focusedWindow(app)
        return (FocusTarget(pid: pid, disposition: disposition, element: element, window: window, shiftHeld: shiftHeld, receipt: receipt), secure)
    }
    private static func focusedWindow(_ app: AXUIElement) -> AXUIElement? {
        guard let value = attribute(app, kAXFocusedWindowAttribute), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }
    private func requireSafeFocus(timeout: Float = 0.5) throws {
        guard frontmostPID() == pid else { throw FocusError.changed }
        guard !IsSecureEventInputEnabled() else { throw FocusError.secure }
        let app = AXUIElementCreateApplication(pid); AXUIElementSetMessagingTimeout(app, timeout)
        let currentElement = Self.focused(app)
        guard focusMatches(capturedElement: element, currentElement: currentElement, capturedWindow: window, currentWindow: Self.focusedWindow(app), equal: { CFEqual($0, $1) }) else { throw FocusError.changed }
        if let element = currentElement {
            AXUIElementSetMessagingTimeout(element, min(timeout, 0.25))
            let role = Self.attribute(element, kAXRoleAttribute) as? String
            let subrole = Self.attribute(element, kAXSubroleAttribute) as? String
            if role == "AXSecureTextField" || subrole == "AXSecureTextField" { throw FocusError.secure }
        }
    }
    private func frontmostPID() -> pid_t? {
        NSWorkspace.shared.frontmostApplication?.processIdentifier
    }
    func sendReturn(isCurrent: () -> Bool = { true }) async throws {
        guard isCurrent() else { throw FocusError.cancelled }
        guard await receipt?.observedPaste() == true else { throw FocusError.unconfirmed }
        guard isCurrent() else { throw FocusError.cancelled }
        try requireSafeFocus()
        guard isCurrent() else { throw FocusError.cancelled }
        let source = CGEventSource(stateID: .hidSystemState)
        try DispatchQueue.main.sync {
            guard isCurrent() else { throw FocusError.cancelled }
            guard frontmostPID() == pid, !IsSecureEventInputEnabled() else { throw FocusError.changed }
            guard let down = CGEvent(keyboardEventSource: source, virtualKey: 36, keyDown: true),
                  let up = CGEvent(keyboardEventSource: source, virtualKey: 36, keyDown: false) else { throw FocusError.eventCreationFailed }
            for event in [down, up] { event.flags = []; event.post(tap: .cghidEventTap) }
            Diagnostics.shared.record(.returnPosted)
        }
    }
    func paste(_ text: String, restoreClipboard: Bool, allowClipboardHistory: Bool, isCurrent: () -> Bool = { true }) throws {
        let modifiers: CGEventFlags = [.maskCommand, .maskControl, .maskAlternate]
        func held() -> Bool {
            !CGEventSource.flagsState(.combinedSessionState).intersection(modifiers).isEmpty
        }
        try requireSafeFocus()
        if held() {
            // Recheck the destination after any wait. With clear modifiers
            // the first check is already the one before clipboard capture.
            let deadline = ProcessInfo.processInfo.systemUptime + 2.0
            try waitForPasteModifiers(
                modifiersHeld: held,
                isCurrent: isCurrent, timedOut: { ProcessInfo.processInfo.systemUptime >= deadline },
                pause: { Thread.sleep(forTimeInterval: 0.01) })
            try requireSafeFocus()
        }
        let board = NSPasteboard.general
        guard isCurrent() else { throw FocusError.cancelled }
        let snapshot = try ClipboardSession.capture(board, restore: restoreClipboard)
        try requireSafeFocus()
        let source = CGEventSource(stateID: .hidSystemState)
        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: false) else { throw FocusError.eventCreationFailed }
        keyDown.flags = .maskCommand; keyUp.flags = .maskCommand
        let before = stopDisposition == .editable ? element.flatMap(AccessibilityReadback.snapshot) : nil
        let observation = try DispatchQueue.main.sync { () throws -> PasteObservation? in
            guard isCurrent() else { throw FocusError.cancelled }
            guard frontmostPID() == pid, !IsSecureEventInputEnabled() else { throw FocusError.changed }
            guard !held() else { throw FocusError.modifiersHeld }
            try ClipboardSession.shared.publish(text, allowClipboardHistory: allowClipboardHistory,
                                                capture: snapshot, receipt: receipt)
            // Clipboard publication can call out to another process.
            guard frontmostPID() == pid, !IsSecureEventInputEnabled(), !held() else {
                throw FocusError.superseded
            }
            keyDown.post(tap: .cgAnnotatedSessionEventTap)
            keyUp.post(tap: .cgAnnotatedSessionEventTap)
            Diagnostics.shared.record(.pastePosted)
            let observation = before.map { _ in
                PasteObservation { matched in
                    Diagnostics.shared.record(matched ? .pasteObserved : .pasteUnconfirmed)
                }
            }
            receipt?.submit(observing: observation)
            return observation
        }
        guard let before, let observation, element != nil else {
            Diagnostics.shared.record(.pasteUnconfirmed)
            return
        }
        observation.observe { [self] ticket in
            guard let element, ticket.current, frontmostPID() == pid else { return .rejected }
            do { try requireSafeFocus(timeout: 0.08) }
            catch FocusError.secure { return .rejected }
            catch { return .pending }
            guard ticket.current, frontmostPID() == pid else { return .rejected }
            return AccessibilityReadback.check(before: before, text: text, element: element, ticket: ticket)
        }
    }
}
