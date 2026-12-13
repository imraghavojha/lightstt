import AppKit
import ApplicationServices
import Carbon
import LightTTSCore
import LightTTSRuntime

extension Notification.Name { static let shortcutsChanged = Notification.Name("LightTTSShortcutsChanged"); static let shortcutCaptureChanged = Notification.Name("LightTTSShortcutCaptureChanged") }

struct Shortcut {
    let code: Int; let flags: NSEvent.ModifierFlags
    var modifierOnly: Bool { [54, 55, 56, 60, 58, 61, 59, 62].contains(code) }
    var carbonFlags: UInt32 { (flags.contains(.command) ? UInt32(cmdKey) : 0) | (flags.contains(.option) ? UInt32(optionKey) : 0) | (flags.contains(.control) ? UInt32(controlKey) : 0) | (flags.contains(.shift) ? UInt32(shiftKey) : 0) }
    static func load(_ key: String, _ modifiers: String, _ fallback: Int, _ defaultFlags: NSEvent.ModifierFlags) -> Shortcut {
        let d = SettingsDefaults.store
        if key == "hotkeyCode" && d.bool(forKey: "rightOption") { return Shortcut(code: 61, flags: []) }
        let code = d.object(forKey: key) as? Int ?? fallback
        let flags = d.object(forKey: modifiers) as? Int ?? Int(defaultFlags.rawValue)
        guard CGKeyCode(exactly: code) != nil, let raw = UInt(exactly: flags) else {
            return Shortcut(code: -1, flags: [])
        }
        return Shortcut(code: code, flags: NSEvent.ModifierFlags(rawValue: raw))
    }
    static var toggle: Shortcut { load("hotkeyCode", "hotkeyModifiers", 49, .option) }
    static var push: Shortcut { load("pushHotkeyCode", "pushHotkeyModifiers", 49, [.option, .shift]) }
    static var cancel: Shortcut { load("cancelHotkeyCode", "cancelHotkeyModifiers", 53, []) }
    static func same(_ a: Shortcut, _ b: Shortcut) -> Bool { ShortcutConflict.matches(code: a.code, modifiers: a.carbonFlags, modifierOnly: a.modifierOnly, otherCode: b.code, otherModifiers: b.carbonFlags) }
}

@MainActor final class HotkeyMonitor {
    // Optional injected configuration is used by the runtime bridge; the legacy app
    // continues to read its existing settings until it is migrated.
    var configuredShortcuts: [UInt32: Shortcut]?
    var configuredMouseButton: Int?
    var captureSuspended: (() -> Bool)?
    private var toggleShortcut: Shortcut { configuredShortcuts?[1] ?? .toggle }
    private var pushShortcut: Shortcut { configuredShortcuts?[2] ?? .push }
    private var cancelShortcut: Shortcut { configuredShortcuts?[3] ?? .cancel }
    private var handler: EventHandlerRef?
    private var installation: UInt64 = 0
    private var installedTrusted = false
    var ready: Bool {
        handler != nil && !registrationFailed && installedTrusted == AXIsProcessTrusted()
    }
    private var refs: [UInt32: EventHotKeyRef] = [:]
    private var global: Any?
    private var local: Any?
    var onContact: ((Bool) -> Void)?
    private func contactChanged() { onContact?(toggleState.isPressed || !active.isEmpty) }
    private var active: Set<UInt32> = [] { didSet { if oldValue.isEmpty != active.isEmpty { contactChanged() } } }
    private var toggleContact = ShortcutContact()
    private var pushContact = ShortcutContact()
    private var mouseContact = ShortcutContact()
    private var workspaceObservers: [NSObjectProtocol] = []
    private var unlockObserver: NSObjectProtocol?
    private var toggleState = ToggleShortcutState() { didSet { if oldValue.isPressed != toggleState.isPressed { contactChanged() } } }
    private var cancelState = CancelRegistrationState()
    private var recording: Bool { cancelState.recording }
    private(set) var registrationFailed = false
    var onShortcut: ((Bool) -> Void)?; var onEscape: (() -> Void)?; var onPush: ((Bool) -> Void)?; var onMouse: ((Bool) -> Void)?
    func install() -> Bool {
        stop()
        registrationFailed = false
        var types = [EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)), EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased))]
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID(); guard GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr else { return OSStatus(eventNotHandledErr) }
            guard id.signature == 0x4c545453, (1...3).contains(id.id) else { return OSStatus(eventNotHandledErr) }
            let down = GetEventKind(event) == UInt32(kEventHotKeyPressed)
            MainActor.assumeIsolated { Unmanaged<HotkeyMonitor>.fromOpaque(context).takeUnretainedValue().dispatch(id.id, down) }
            return noErr
        }, types.count, &types, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard status == noErr, handler != nil else {
            registrationFailed = true
            return false
        }
        cancelState.setInstalled(true)
        register(toggleShortcut, id: 1)
        if pushAvailable { register(pushShortcut, id: 2) }
        // Ordinary key combinations use Carbon hot keys, which wake LightTTS only when pressed.
        // The global monitor sees every keystroke in every app, so it is installed only for
        // modifier-only and mouse-button shortcuts, with just the events they need.
        let mask = monitoredEvents
        installedTrusted = AXIsProcessTrusted()
        let token = installation
        if installedTrusted, !mask.isEmpty {
            local = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
                MainActor.assumeIsolated {
                    guard let self, self.installation == token else { return }
                    self.handle(event)
                }
                return event
            }
            global = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
                // Both NSEvent monitor handlers run on the main thread. Preserve
                // ordering across an app switch between a key down and its release.
                MainActor.assumeIsolated {
                    guard let self, self.installation == token else { return }
                    self.handle(event)
                }
            }
        }
        if cancelState.shouldRegister { registerCancel() }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.sessionDidBecomeActiveNotification, NSWorkspace.screensDidWakeNotification, NSWorkspace.didActivateApplicationNotification] {
            workspaceObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, self.installation == token else { return }
                    if name == NSWorkspace.didActivateApplicationNotification {
                        self.reconcile(held: self.held)
                    } else { self.resynchronize() }
                }
            })
        }
        unlockObserver = DistributedNotificationCenter.default().addObserver(forName: Notification.Name("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.installation == token else { return }
                self.resynchronize()
            }
        }
        return !registrationFailed
    }
    var monitoredEvents: NSEvent.EventTypeMask {
        var mask: NSEvent.EventTypeMask = []
        if toggleShortcut.modifierOnly || (pushAvailable && pushShortcut.modifierOnly) || cancelShortcut.modifierOnly { mask.insert(.flagsChanged) }
        // A key pressed while a modifier-only toggle is held marks it as part of a chord.
        if toggleShortcut.modifierOnly { mask.insert(.keyDown) }
        if (configuredMouseButton ?? (SettingsDefaults.store.object(forKey: "mouseShortcut") as? Int ?? -1)) >= 0 { mask.formUnion([.otherMouseDown, .otherMouseUp]) }
        return mask
    }
    private var pushAvailable: Bool { (configuredShortcuts == nil ? SettingsDefaults.store.bool(forKey: "pushShortcutEnabled") : configuredShortcuts?[2] != nil) && !Shortcut.same(toggleShortcut, pushShortcut) }
    private func register(_ shortcut: Shortcut, id: UInt32) {
        guard !shortcut.modifierOnly else { return }
        guard CGKeyCode(exactly: shortcut.code) != nil else {
            registrationFailed = true
            return
        }
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(UInt32(shortcut.code), shortcut.carbonFlags, EventHotKeyID(signature: 0x4c545453, id: id), GetApplicationEventTarget(), 0, &ref)
        traceCancel("register id=\(id) code=\(shortcut.code) modifiers=\(shortcut.carbonFlags) status=\(status)")
        if status == noErr, let ref { refs[id] = ref } else { registrationFailed = true }
    }
    func setRecording(_ value: Bool) {
        guard recording != value else { return }; cancelState.setRecording(value)
        if cancelState.shouldRegister { registerCancel() } else if let ref = refs.removeValue(forKey: 3) { UnregisterEventHotKey(ref); traceCancel("unregistered") } else { traceCancel("inactive") }
        active.remove(3)
    }
    private static let tracing = ProcessInfo.processInfo.environment["LIGHTTTS_TRACE"] == "1"
    private func traceCancel(_ status: @autoclosure () -> String) {
        if Self.tracing { NSLog("LIGHTTTS_TRACE cancel %@", status()) }
    }
    private func registerCancel() {
        let shortcut = cancelShortcut
        if shortcut.modifierOnly { traceCancel("modifier cancel uses flags monitor") }
        else { register(shortcut, id: 3) }
    }
    func dispatch(_ id: UInt32, _ down: Bool) {
        traceCancel("dispatch id=\(id) down=\(down) recording=\(recording)")
        guard !(captureSuspended?() ?? (ShortcutButton.isRecording || MouseShortcutButton.isRecording)) else { return }
        if id == 1 {
            if toggleState.key(down) {
                toggleContact.begin(at: ProcessInfo.processInfo.systemUptime, heldAtPress: installedTrusted && held(1))
                onShortcut?(true)
            } else if !down { toggleContact.clear() }
            return
        }
        // Mouse-down events have no key-repeat. A previous cancelled take that
        // missed mouse-up must not consume the next hardware press.
        if id == 4 && down && !recording { active.remove(4) }
        if down { toggleState.usedInChord(); guard active.insert(id).inserted else { return } } else { guard active.remove(id) != nil else { return } }
        switch id {
        case 2:
            if down { pushContact.begin(at: ProcessInfo.processInfo.systemUptime, heldAtPress: installedTrusted && held(2)) }
            else { pushContact.clear() }
            onPush?(down)
        case 3:
            if down && recording { onEscape?() }
        case 4:
            if down { mouseContact.begin(at: ProcessInfo.processInfo.systemUptime, minimumHold: 0.3) }
            else { mouseContact.clear() }
            onMouse?(down)
        default: break
        }
    }
    // No timer and no inspection of arbitrary shortcuts. A transient loss
    // of access or a short mouse tap must never cut a recording short.
    func recordingProgress() {
        guard recording, installedTrusted, toggleState.isPressed || !active.isEmpty else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if toggleState.isPressed, toggleContact.released(at: now, read: { [self] in trustedState(1) }) {
            Diagnostics.shared.record(.contactReleased)
            dispatch(1, false)
        }
        if active.contains(2), pushContact.released(at: now, read: { [self] in trustedState(2) }) {
            Diagnostics.shared.record(.contactReleased)
            dispatch(2, false)
        }
        if active.contains(4), mouseContact.released(at: now, read: { [self] in trustedState(4) }) {
            Diagnostics.shared.record(.contactReleased)
            dispatch(4, false)
        }
    }
    private func trustedState(_ id: UInt32) -> Bool? {
        if held(id) { return true }
        return AXIsProcessTrusted() && CGPreflightListenEventAccess() ? false : nil
    }
    private func handle(_ event: NSEvent) {
        if event.type == .otherMouseDown || event.type == .otherMouseUp {
            guard event.buttonNumber == (configuredMouseButton ?? (SettingsDefaults.store.object(forKey: "mouseShortcut") as? Int ?? -1)) else { return }
            dispatch(4, event.type == .otherMouseDown); return
        }
        if event.type == .keyDown {
            toggleState.usedInChord()
            return
        }
        let currentFlags = UInt(CGEventSource.flagsState(.combinedSessionState).rawValue)
        let shortcuts: [(UInt32, Shortcut)] = [(1, toggleShortcut)] + (pushAvailable ? [(UInt32(2), pushShortcut)] : []) + (recording ? [(UInt32(3), cancelShortcut)] : [])
        if toggleShortcut.modifierOnly {
            if toggleState.flagsChanged(code: Int(event.keyCode), shortcutCode: toggleShortcut.code, eventFlags: event.modifierFlags.rawValue, currentFlags: currentFlags) { onShortcut?(true) }
        }
        // Recover a missed modifier push-to-talk release even when this event is unrelated.
        if pushAvailable && pushShortcut.modifierOnly && Int(event.keyCode) != pushShortcut.code && !ToggleShortcutState.held(code: pushShortcut.code, flags: currentFlags) && active.contains(2) { dispatch(2, false) }
        for (id, shortcut) in shortcuts where id != 1 && shortcut.modifierOnly && shortcut.code == Int(event.keyCode) {
            let down = ToggleShortcutState.held(code: shortcut.code, flags: event.modifierFlags.rawValue)
            dispatch(id, down)
        }
    }
    private func held(_ id: UInt32) -> Bool {
        if id == 4 {
            let button = configuredMouseButton ?? (SettingsDefaults.store.object(forKey: "mouseShortcut") as? Int ?? -1)
            guard (0..<Int.bitWidth).contains(button) else { return false }
            return NSEvent.pressedMouseButtons & (1 << button) != 0
        }
        let shortcut = id == 1 ? toggleShortcut : (id == 2 ? pushShortcut : cancelShortcut)
        if shortcut.modifierOnly {
            let flags = UInt(CGEventSource.flagsState(.combinedSessionState).rawValue)
            return ToggleShortcutState.held(code: shortcut.code, flags: flags)
        }
        guard let code = CGKeyCode(exactly: shortcut.code) else { return false }
        return CGEventSource.keyState(.combinedSessionState, key: code)
    }

    func reconcile(held: (UInt32) -> Bool) {
        if toggleState.isPressed && !held(1) { toggleContact.clear(); toggleState.reset() }
        for id in active where !held(id) { dispatch(id, false) }
    }

    private func resynchronize() {
        toggleContact.clear()
        pushContact.clear()
        mouseContact.clear()
        toggleState.reset()
        if active.contains(2) { onPush?(false) }
        if active.contains(4) { onMouse?(false) }
        active.removeAll()
    }
    func stop() {
        installation &+= 1
        cancelState.setInstalled(false)
        traceCancel("monitor stopped")
        for ref in refs.values { UnregisterEventHotKey(ref) }; refs.removeAll()
        if let handler { RemoveEventHandler(handler) }; handler = nil
        if let global { NSEvent.removeMonitor(global) }; global = nil
        if let local { NSEvent.removeMonitor(local) }; local = nil
        for observer in workspaceObservers { NSWorkspace.shared.notificationCenter.removeObserver(observer) }; workspaceObservers.removeAll()
        if let unlockObserver { DistributedNotificationCenter.default().removeObserver(unlockObserver) }; unlockObserver = nil
        resynchronize()
    }
}
