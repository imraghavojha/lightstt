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
    private static func pair(_ element: AXUIElement, _ a: String, _ b: String, atStop: Bool) -> (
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
                    // At Stop, an empty primary slot in a multi-attribute
                    // response can mask the focused field or its role. One
                    // direct read here binds the ticket before inference.
                    // Never retarget at publication or retry the command.
                    if atStop, index == 0, error == .noValue {
                        let original: Float = key == kAXRoleAttribute ? 0.25 : 0.5
                        AXUIElementSetMessagingTimeout(element, 0.04)
                        defer { AXUIElementSetMessagingTimeout(element, original) }
                        return attribute(element, key)
                    }
                    return nil
                }
                return attribute(element, key)
            }
            if value is NSNull { return attribute(element, key) }
            return value
        }
        return (field(0, a), field(1, b))
    }

    private static func focus(_ app: AXUIElement, atStop: Bool = false) -> (
        AXUIElement?, AXUIElement?
    ) {
        func target(_ value: CFTypeRef?) -> AXUIElement? {
            guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
            return (value as! AXUIElement)
        }
        let (element, window) = pair(
            app, kAXFocusedUIElementAttribute, kAXFocusedWindowAttribute, atStop: atStop)
        return (target(element), target(window))
    }

    private static func roles(_ element: AXUIElement?, atStop: Bool = false) -> (String?, String?) {
        guard let element else { return (nil, nil) }
        let (role, subrole) = pair(element, kAXRoleAttribute, kAXSubroleAttribute, atStop: atStop)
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
        let (element, window) = focus(app, atStop: true)
        if let element { AXUIElementSetMessagingTimeout(element, 0.25) }
        let (role, subrole) = roles(element, atStop: true)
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
        var verified = false
        defer {
            Diagnostics.shared.trace(
                verified ? .focusVerified : .focusChanged, attempt: receipt?.attempt)
        }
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
        verified = true
    }
    // A positive system-wide answer always wins, including an app switch.
    // Chrome on macOS 27 can return cannotComplete here even when its own
    // AXFrontmost and focused window are available. Never trust a cached
    // NSWorkspace PID alone, or retry a command after posting it.
    static func liveFocusMatches(
        expected: pid_t, status: AXError, systemPID: pid_t?, verifyWindow: () -> Bool
    ) -> Bool {
        switch status {
        case .success: return systemPID == expected
        case .cannotComplete, .noValue: return verifyWindow()
        default: return false
        }
    }

    private func hasLiveFocus() -> Bool {
        guard !Thread.isMainThread else { return false }
        let system = AXUIElementCreateSystemWide()
        var value: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(
            system, kAXFocusedApplicationAttribute as CFString, &value)
        var systemPID: pid_t?
        if status == .success, let value, CFGetTypeID(value) == AXUIElementGetTypeID() {
            var process: pid_t = 0
            if AXUIElementGetPid(value as! AXUIElement, &process) == .success {
                systemPID = process
            }
        }
        return Self.liveFocusMatches(expected: pid, status: status, systemPID: systemPID) {
            guard let window, frontmostPID() == pid else { return false }
            let app = AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(app, 0.1)
            guard let active = Self.attribute(app, kAXFocusedWindowAttribute),
                CFGetTypeID(active) == AXUIElementGetTypeID(), CFEqual(window, active)
            else { return false }
            return Self.attribute(app, kAXFrontmostAttribute) as? Bool == true
        }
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
        guard hasLiveFocus() else { throw FocusError.changed }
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
        Diagnostics.shared.trace(
            restoreClipboard ? .clipboardSnapshot : .clipboardSkipped, attempt: receipt?.attempt)
        let snapshot = try ClipboardSession.capture(board, restore: restoreClipboard)
        Diagnostics.shared.trace(.clipboardPrepared, attempt: receipt?.attempt)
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
        let unchanged = (try? requireSafeFocus()) != nil
        @MainActor func validatePublication(_ unchanged: Bool) throws {
            guard isCurrent() else { throw FocusError.cancelled }
            guard board.changeCount == published else { throw FocusError.superseded }
            guard unchanged, frontmostPID() == pid, !IsSecureEventInputEnabled(),
                !held()
            else {
                if !restoreClipboard { receipt?.submit() }
                throw FocusError.destinationMoved
            }
        }
        try DispatchQueue.main.sync { try validatePublication(unchanged) }
        let active = hasLiveFocus()
        let observation = try DispatchQueue.main.sync { () throws -> PasteObservation? in
            try validatePublication(active)
            keyDown.postToPid(pid)
            keyUp.postToPid(pid)
            Diagnostics.shared.record(.pastePosted, attempt: attempt)
            let observation = before.map { _ in
                PasteObservation(duration: .milliseconds(2400)) { matched in
                    Diagnostics.shared.record(
                        matched ? .pasteObserved : .pasteUnconfirmed, attempt: attempt)
                }
            }
            if observation == nil {
                ClipboardSession.shared.postedWithoutRange(revision: published)
            }
            receipt?.submit(observing: observation)
            return observation
        }
        // Losing focus at the last instruction cannot be made atomic.
        // Never resend or infer a receipt from a successfully posted key.
        let moved = !hasLiveFocus()
        guard let before, let observation, element != nil else {
            Diagnostics.shared.record(.pasteUnconfirmed, attempt: attempt)
            if moved { throw FocusError.focusLostAfterPost }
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
        if moved { throw FocusError.focusLostAfterPost }
    }
}
