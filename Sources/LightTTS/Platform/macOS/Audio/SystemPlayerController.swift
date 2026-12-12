import AppKit
import LightTTSRuntime

enum AutomationPlayers {
    static let supported = [("Music", "com.apple.Music"), ("Spotify", "com.spotify.client")]
    static func requestRunning() {
        let bundles = supported.map(\.1).filter {
            !NSRunningApplication.runningApplications(withBundleIdentifier: $0).isEmpty
        }
        DispatchQueue.global(qos: .userInitiated).async {
            for bundle in bundles {
                let target = NSAppleEventDescriptor(bundleIdentifier: bundle)
                _ = AEDeterminePermissionToAutomateTarget(
                    target.aeDesc, typeWildCard, typeWildCard, true)
            }
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .automationPermissionChanged, object: nil)
            }
        }
    }
}
extension Notification.Name {
    static let automationPermissionChanged = Notification.Name(
        "LightTTSAutomationPermissionChanged")
}

protocol PlayerEventTransport {
    func authorized(_ identifier: String) -> Bool
    func exchange(_ event: NSAppleEventDescriptor) -> NSAppleEventDescriptor?
}

private struct AppleEvents: PlayerEventTransport {
    func authorized(_ identifier: String) -> Bool {
        let result = PermissionResult()
        let semaphore = DispatchSemaphore(value: 0)
        DispatchQueue.global(qos: .utility).async {
            let target = NSAppleEventDescriptor(bundleIdentifier: identifier)
            result.set(
                AEDeterminePermissionToAutomateTarget(
                    target.aeDesc, typeWildCard, typeWildCard, false) == noErr)
            semaphore.signal()
        }
        return semaphore.wait(timeout: .now() + 1) == .success && result.allowed
    }

    func exchange(_ event: NSAppleEventDescriptor) -> NSAppleEventDescriptor? {
        try? event.sendEvent(
            options: [
                .waitForReply,
                NSAppleEventDescriptor.SendOptions(rawValue: UInt(kAEDoNotPromptForUserConsent)),
            ], timeout: 0.5)
    }
}

final class SystemPlayerController: PlayerControlling {
    private let intent = PlayerIntentTracker()
    private var observers: [NSObjectProtocol] = []
    private let transport: any PlayerEventTransport
    init(transport: any PlayerEventTransport = AppleEvents()) {
        self.transport = transport
        for (name, bundle) in [
            ("com.apple.Music.playerInfo", "com.apple.Music"),
            ("com.spotify.client.PlaybackStateChanged", "com.spotify.client"),
        ] {
            observers.append(
                DistributedNotificationCenter.default().addObserver(
                    forName: Notification.Name(name), object: nil, queue: nil
                ) { [weak self] notification in
                    guard let self else { return }
                    let state = notification.userInfo?["Player State"] as? String
                    let item =
                        notification.userInfo?["PersistentID"] ?? notification.userInfo?["Track ID"]
                    self.intent.playbackChanged(
                        bundle: bundle, state: state?.lowercased() ?? "unknown",
                        item: (item as? AnyHashable)?.hashValue)
                })
        }
    }
    deinit {
        for observer in observers {
            DistributedNotificationCenter.default().removeObserver(observer)
        }
    }
    func observedPause(_ player: String) { intent.observedPause(player) }
    func ownershipValid(_ player: String) -> Bool { intent.valid(player) }
    func runningPlayers() -> [String] {
        AutomationPlayers.supported.flatMap { _, bundle in
            NSRunningApplication.runningApplications(withBundleIdentifier: bundle).compactMap {
                app in
                PlayerIdentity.token(for: app).map {
                    "\(bundle)|\(app.processIdentifier)|\($0)"
                }
            }
        }
    }
    private func bundle(_ player: String) -> String { String(player.split(separator: "|")[0]) }
    func authorized(_ player: String) -> Bool {
        transport.authorized(bundle(player))
    }
    private func code(_ value: String) -> UInt32 {
        value.utf8.reduce(0) { ($0 << 8) | UInt32($1) }
    }
    private func send(
        _ eventClass: String, _ eventID: String, player: String, property: Bool = false
    ) -> NSAppleEventDescriptor? {
        let identity = player.split(separator: "|")
        guard identity.count == 3, let pid = Int32(identity[1]), runningPlayers().contains(player)
        else { return nil }
        let target = NSAppleEventDescriptor(processIdentifier: pid)
        let event = NSAppleEventDescriptor(
            eventClass: code(eventClass), eventID: code(eventID), targetDescriptor: target,
            returnID: AEReturnID(kAutoGenerateReturnID),
            transactionID: AETransactionID(kAnyTransactionID))
        if property {
            let specifier = NSAppleEventDescriptor.record()
            specifier.setDescriptor(
                NSAppleEventDescriptor(typeCode: code("prop")), forKeyword: code("want"))
            specifier.setDescriptor(
                NSAppleEventDescriptor(enumCode: code("prop")), forKeyword: code("form"))
            specifier.setDescriptor(
                NSAppleEventDescriptor(typeCode: code("pPlS")), forKeyword: code("seld"))
            specifier.setDescriptor(NSAppleEventDescriptor.null(), forKeyword: code("from"))
            guard let object = specifier.coerce(toDescriptorType: code("obj ")) else { return nil }
            event.setParam(object, forKeyword: code("----"))
        }
        guard let response = transport.exchange(event),
            (response.paramDescriptor(forKeyword: code("errn"))?.int32Value ?? 0) == 0
        else { return nil }
        return response
    }
    func state(_ player: String) -> String? {
        guard
            let result = send("core", "getd", player: player, property: true)?.paramDescriptor(
                forKeyword: code("----"))
        else { return nil }
        switch result.enumCodeValue {
        case code("kPSP"): return "playing"
        case code("kPSp"): return "paused"
        case code("kPSS"): return "stopped"
        default: return nil
        }
    }
    func pause(_ player: String) -> Bool {
        intent.begin(player)
        let sent = send(eventClass(player), "Paus", player: player) != nil
        if !sent { intent.cancel(player) }
        return sent
    }
    func resume(_ player: String) -> Bool {
        guard intent.valid(player) else { return false }
        intent.cancel(player)
        Diagnostics.shared.record(.resumeRequested)
        return send(eventClass(player), "Play", player: player) != nil
    }
    private func eventClass(_ player: String) -> String {
        bundle(player) == "com.spotify.client" ? "spfy" : "hook"
    }
}

private final class PermissionResult: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false
    func set(_ allowed: Bool) {
        lock.lock()
        value = allowed
        lock.unlock()
    }
    var allowed: Bool {
        lock.lock()
        defer { lock.unlock() }
        return value
    }
}
