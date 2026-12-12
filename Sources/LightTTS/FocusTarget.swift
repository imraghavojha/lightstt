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
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else {
            return nil
        }
        return value
    }
    // Each pair describes the same point in time. Some applications only
    // support singular lookups, so preserve their original fallback path.
    private static func pair(_ element: AXUIElement, _ a: String, _ b: String) -> (
        CFTypeRef?, CFTypeRef?
    ) {
        var result: CFArray?
        guard
            AXUIElementCopyMultipleAttributeValues(
                element, [a, b] as CFArray, AXCopyMultipleAttributeOptions(rawValue: 0), &result)
                == .success,
            let fields = result as? [Any], fields.count == 2
        else { return (attribute(element, a), attribute(element, b)) }
        func field(_ index: Int, _ key: String) -> CFTypeRef? {
            let value = fields[index] as CFTypeRef
            if CFGetTypeID(value) == AXValueGetTypeID() {
                let failure = value as! AXValue
                var error = AXError.success
                if AXValueGetType(failure) == .axError, AXValueGetValue(failure, .axError, &error),
                    error == .noValue || error == .attributeUnsupported
                {
                    return nil
                }
                return attribute(element, key)
            }
            if value is NSNull { return attribute(element, key) }
            return value
        }
        return (field(0, a), field(1, b))
    }

    private static func focus(_ app: AXUIElement) -> (AXUIElement?, AXUIElement?) {
        func target(_ value: CFTypeRef?) -> AXUIElement? {
            guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
            return (value as! AXUIElement)
        }
        let (element, window) = pair(app, kAXFocusedUIElementAttribute, kAXFocusedWindowAttribute)
        return (target(element), target(window))
    }

    private static func roles(_ element: AXUIElement?) -> (String?, String?) {
        guard let element else { return (nil, nil) }
        let (role, subrole) = pair(element, kAXRoleAttribute, kAXSubroleAttribute)
        return (role as? String, subrole as? String)
    }

    private static func isOpaque(_ app: NSRunningApplication?) -> Bool {
        let id = app?.bundleIdentifier?.lowercased() ?? ""
        let browsers = [
            "chrome", "chromium", "safari", "firefox", "edge", "brave", "arc", "opera", "vivaldi",
        ]
        if browsers.contains(where: { id.contains($0) }) { return true }
        guard let url = app?.bundleURL else { return false }
        return FileManager.default.fileExists(
            atPath: url.appendingPathComponent("Contents/Frameworks/Electron Framework.framework")
                .path)
    }
    private init(
        pid: pid_t, disposition: FocusDisposition, element: AXUIElement?, window: AXUIElement?,
        shiftHeld: Bool, receipt: SubmissionReceipt?
    ) {
        self.receipt = receipt
        self.pid = pid
        self.stopDisposition = disposition
        self.element = element
        self.window = window
        self.shiftHeldAtStop = shiftHeld
    }
    static func capture(
        frontPID: pid_t?, shiftHeld: Bool = false, receipt: SubmissionReceipt? = nil
    ) -> (target: FocusTarget?, secure: Bool) {
        let secure = IsSecureEventInputEnabled()
        guard let pid = frontPID else { return (nil, secure) }
        let running = NSRunningApplication(processIdentifier: pid)
        let opaque = isOpaque(running)
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.5)
        if opaque {
            cacheLock.lock()
            // Do not hold a shared lock across an IPC to an unresponsive target.
            if enabledPIDs.count >= 16 { enabledPIDs.removeAll(keepingCapacity: true) }
            let needsEnable = enabledPIDs.insert(pid).inserted
            cacheLock.unlock()
            if needsEnable,
                AXUIElementSetAttributeValue(
                    app, "AXManualAccessibility" as CFString, kCFBooleanTrue) != .success
            {
                cacheLock.lock()
                enabledPIDs.remove(pid)
                cacheLock.unlock()
            }
        }
        let (element, window) = focus(app)
        if let element { AXUIElementSetMessagingTimeout(element, 0.25) }
        let (role, subrole) = roles(element)
        let disposition = focusDisposition(
            role: role, subrole: subrole,
            secureInput: secure,
            isOwnApp: pid == ProcessInfo.processInfo.processIdentifier
                || running?.bundleIdentifier == Bundle.main.bundleIdentifier,
            isFinder: running?.bundleIdentifier == "com.apple.finder", isOpaqueApp: opaque)
        return (
            FocusTarget(
                pid: pid, disposition: disposition, element: element, window: window,
                shiftHeld: shiftHeld, receipt: receipt), secure
        )
    }
    private func requireSafeFocus(timeout: Float = 0.5) throws {
        guard frontmostPID() == pid else { throw FocusError.changed }
        guard !IsSecureEventInputEnabled() else { throw FocusError.secure }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, timeout)
        let (currentElement, currentWindow) = Self.focus(app)
        guard
            focusMatches(
                capturedElement: element, currentElement: currentElement, capturedWindow: window,
                currentWindow: currentWindow, equal: { CFEqual($0, $1) })
        else { throw FocusError.changed }
        if let element = currentElement {
            AXUIElementSetMessagingTimeout(element, min(timeout, 0.25))
            let (role, subrole) = Self.roles(element)
            if role == "AXSecureTextField" || subrole == "AXSecureTextField" {
                throw FocusError.secure
            }
        }
    }
    private func hasLiveFocus() -> Bool {
        guard let value = Self.attribute(AXUIElementCreateSystemWide(), kAXFocusedApplicationAttribute),
            CFGetTypeID(value) == AXUIElementGetTypeID() else { return false }
        var process: pid_t = 0
        return AXUIElementGetPid(value as! AXUIElement, &process) == .success && process == pid
    }
    private func menuPaste() -> AXUIElement? {
        func children(_ item: AXUIElement) -> [AXUIElement] {
            Self.attribute(item, kAXChildrenAttribute) as? [AXUIElement] ?? []
        }
        let app = AXUIElementCreateApplication(pid)
        guard let v = Self.attribute(app,kAXMenuBarAttribute), CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
        let groups = children(v as! AXUIElement)
        for group in groups {
            for menu in children(group) {
                for action in children(menu) {
                    if let command = Self.attribute(action, kAXMenuItemCmdCharAttribute) as? String, command.lowercased() == "v",
                        (Self.attribute(action, kAXMenuItemCmdModifiersAttribute) as? Int) == 0 { return action }
                }
            }
        }
        return nil
    }
    private func frontmostPID() -> pid_t? {
        NSWorkspace.shared.frontmostApplication?.processIdentifier
    }
    func sendReturn(isCurrent: () -> Bool = { true }) async throws {
        guard isCurrent() else { throw FocusError.cancelled }
        guard let deadline = await receipt?.confirmedReturnDeadline() else {
            throw FocusError.unconfirmed
        }
        guard isCurrent() else { throw FocusError.cancelled }
        try requireSafeFocus()
        guard isCurrent() else { throw FocusError.cancelled }
        let source = CGEventSource(stateID: .hidSystemState)
        try DispatchQueue.main.sync {
            guard isCurrent() else { throw FocusError.cancelled }
            guard frontmostPID() == pid, !IsSecureEventInputEnabled() else {
                throw FocusError.changed
            }
            guard let down = CGEvent(keyboardEventSource: source, virtualKey: 36, keyDown: true),
                let up = CGEvent(keyboardEventSource: source, virtualKey: 36, keyDown: false)
            else { throw FocusError.eventCreationFailed }
            guard DispatchTime.now() < deadline else { throw FocusError.unconfirmed }
            for event in [down, up] {
                event.flags = []
                event.postToPid(pid)
            }
            Diagnostics.shared.record(.returnPosted, attempt: receipt?.attempt)
        }
    }
    func paste(
        _ text: String, restoreClipboard: Bool, allowClipboardHistory: Bool,
        isCurrent: () -> Bool = { true }
    ) throws {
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
                isCurrent: isCurrent,
                timedOut: { ProcessInfo.processInfo.systemUptime >= deadline },
                pause: { Thread.sleep(forTimeInterval: 0.01) })
            try requireSafeFocus()
        }
        let board = NSPasteboard.general
        guard isCurrent() else { throw FocusError.cancelled }
        let snapshot = try ClipboardSession.capture(board, restore: restoreClipboard)
        try requireSafeFocus()
        let source = CGEventSource(stateID: .hidSystemState)
        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: true),
            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: false)
        else { throw FocusError.eventCreationFailed }
        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand
        let before =
            stopDisposition == .editable ? element.flatMap(AccessibilityReadback.snapshot) : nil
        let attempt = receipt?.attempt
        let published = try DispatchQueue.main.sync { () throws -> Int in
            guard isCurrent() else { throw FocusError.cancelled }
            guard frontmostPID() == pid, !IsSecureEventInputEnabled() else {
                throw FocusError.changed
            }
            guard !held() else { throw FocusError.modifiersHeld }
            let published = try ClipboardSession.shared.publish(
                text, allowClipboardHistory: allowClipboardHistory,
                capture: snapshot, receipt: receipt)
            // Clipboard publication can call out to another process.
            guard isCurrent() else { throw FocusError.cancelled }
            return published
        }
        // A different control or window can gain focus without changing
        // the frontmost PID. Do the fresh Accessibility IPC off the UI
        // thread, then fence both cancellation and clipboard ownership.
        let menu = menuPaste()
        let unchanged = (try? requireSafeFocus()) != nil
        let observation = try DispatchQueue.main.sync { () throws -> PasteObservation? in
            guard isCurrent() else { throw FocusError.cancelled }
            guard board.changeCount == published else { throw FocusError.superseded }
            guard unchanged, frontmostPID() == pid, hasLiveFocus(), !IsSecureEventInputEnabled(), !held() else {
                if !restoreClipboard { receipt?.submit() }
                throw FocusError.destinationMoved
            }
            let action: Int
            if let menu {
                action = Int(-AXUIElementPerformAction(menu, kAXPressAction as CFString).rawValue)
            } else {
                keyDown.postToPid(pid)
                keyUp.postToPid(pid)
                action = 500
            }
            print("method", action)
            fflush(stdout)
            Diagnostics.shared.record(.pastePosted, attempt: attempt)
            let observation = before.map { _ in
                PasteObservation(duration: .milliseconds(2400)) { matched in
                    Diagnostics.shared.record(
                        matched ? .pasteObserved : .pasteUnconfirmed, attempt: attempt)
                }
            }
            receipt?.submit(observing: observation)
            return observation
        }
        guard let before, let observation, element != nil else {
            Diagnostics.shared.record(.pasteUnconfirmed, attempt: attempt)
            return
        }
        observation.observe(changed: { [self] in
            guard let element, frontmostPID() == pid, !IsSecureEventInputEnabled() else {
                return true
            }
            guard let current = AccessibilityReadback.snapshot(element) else { return false }
            return current != before
        }) { [self] ticket in
            guard let element, ticket.current, frontmostPID() == pid else { return .rejected }
            do { try requireSafeFocus(timeout: 0.55) } catch FocusError.secure {
                return .rejected
            } catch { return .pending }
            guard ticket.current, frontmostPID() == pid else { return .rejected }
            return AccessibilityReadback.check(
                before: before, text: text, element: element, ticket: ticket)
        }
    }
}
