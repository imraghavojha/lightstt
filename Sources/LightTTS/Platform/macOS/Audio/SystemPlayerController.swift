import AppKit
import LightTTSRuntime

enum AutomationPlayers {
    static let supported = [("Music", "com.apple.Music"), ("Spotify", "com.spotify.client")]
    static let permission = PlayerPermissionProbe(players: supported.map(\.1)) { player in
        let target = NSAppleEventDescriptor(bundleIdentifier: player)
        switch AEDeterminePermissionToAutomateTarget(
            target.aeDesc, typeWildCard, typeWildCard, false)
        {
        case OSStatus(noErr): return .allowed
        case OSStatus(errAEEventWouldRequireUserConsent): return .notRequested
        case OSStatus(errAEEventNotPermitted): return .denied
        default: return .unavailable
        }
    }
    static func runningBundles() -> [String] {
        supported.map(\.1).filter {
            !NSRunningApplication.runningApplications(withBundleIdentifier: $0).isEmpty
        }
    }
    static func requestRunning() {
        let bundles = runningBundles()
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
    var permissionProbe: PlayerPermissionProbe? { get }
    func authorized(_ identifier: String) -> Bool
    func exchange(_ event: NSAppleEventDescriptor) -> NSAppleEventDescriptor?
}

extension PlayerEventTransport {
    var permissionProbe: PlayerPermissionProbe? { nil }
}

private struct AppleEvents: PlayerEventTransport {
    var permissionProbe: PlayerPermissionProbe? { AutomationPlayers.permission }

    func authorized(_ identifier: String) -> Bool {
        AutomationPlayers.permission.check(identifier) == .allowed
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
    private let only: String?
    private let intent = PlayerIntentTracker()
    private var observers: [NSObjectProtocol] = []
    private let transport: any PlayerEventTransport
    private let trace: PlaybackTrace
    init(
        transport: any PlayerEventTransport = AppleEvents(), trace: PlaybackTrace = PlaybackTrace(),
        only: String? = nil
    ) {
        self.only = only
        self.trace = trace
        self.transport = transport
        for (name, bundle) in [
            ("com.apple.Music.playerInfo", "com.apple.Music"),
            ("com.spotify.client.PlaybackStateChanged", "com.spotify.client"),
        ] {
            guard only == nil || only == bundle else { continue }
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
    // A distributed player notification may be delayed, coalesced or absent.
    // Keep only an ephemeral in-process hash for the lifetime of the claim.
    private var tracks: [String: Int] = [:]

    func preparePause(_ player: String) {
        // The player can change tracks without a notification while the pause
        // reply is pending. A read after the command cannot establish ownership.
        intent.begin(player)
        tracks[player] = track(player)
    }

    func observedPause(_ player: String) {
        intent.observedPause(player)
        if !ownershipValid(player) { intent.cancel(player) }
    }

    func ownershipValid(_ player: String) -> Bool {
        guard intent.valid(player) else { return false }
        guard let paused = tracks[player], let current = track(player) else {
            trace.record(.resumeUnconfirmed)
            return false
        }
        guard paused == current, intent.valid(player) else {
            trace.record(.playbackChanged)
            intent.cancel(player)
            return false
        }
        return true
    }

    private func track(_ player: String) -> Int? {
        let key = bundle(player) == "com.spotify.client" ? "ID  " : "pPID"
        guard
            let result = send("core", "getd", player: player, properties: ["pTrk", key])?
                .paramDescriptor(forKeyword: code("----")),
            [code("utxt"), code("utf8"), code("ut16"), code("TEXT")].contains(
                result.descriptorType),
            let value = result.stringValue, !value.isEmpty
        else { return nil }
        return value.hashValue
    }
    func runningPlayers() -> [String] {
        AutomationPlayers.supported.compactMap { _, bundle in
            only == nil || only == bundle ? bundle : nil
        }.flatMap { bundle in
            NSRunningApplication.runningApplications(withBundleIdentifier: bundle).compactMap {
                app in
                PlayerIdentity.token(for: app).map {
                    "\(bundle)|\(app.processIdentifier)|\($0)"
                }
            }
        }
    }
    private func bundle(_ player: String) -> String { String(player.split(separator: "|")[0]) }
    var permissionProbe: PlayerPermissionProbe? { transport.permissionProbe }

    func authorized(_ player: String) -> Bool {
        transport.authorized(bundle(player))
    }
    private func code(_ value: String) -> UInt32 {
        value.utf8.reduce(0) { ($0 << 8) | UInt32($1) }
    }
    private func send(
        _ eventClass: String, _ eventID: String, player: String, properties: [String] = []
    ) -> NSAppleEventDescriptor? {
        guard let event = addressed(eventClass, eventID, player: player, properties: properties)
        else { return nil }
        return exchange(event)
    }
    private func addressed(
        _ eventClass: String, _ eventID: String, player: String, properties: [String]
    ) -> NSAppleEventDescriptor? {
        let identity = player.split(separator: "|")
        guard identity.count == 3, let pid = Int32(identity[1]), runningPlayers().contains(player)
        else { return nil }
        let target = NSAppleEventDescriptor(processIdentifier: pid)
        let event = NSAppleEventDescriptor(
            eventClass: code(eventClass), eventID: code(eventID), targetDescriptor: target,
            returnID: AEReturnID(kAutoGenerateReturnID),
            transactionID: AETransactionID(kAnyTransactionID))
        var object = NSAppleEventDescriptor.null()
        for property in properties {
            let specifier = NSAppleEventDescriptor.record()
            specifier.setDescriptor(
                NSAppleEventDescriptor(typeCode: code("prop")), forKeyword: code("want"))
            specifier.setDescriptor(
                NSAppleEventDescriptor(enumCode: code("prop")), forKeyword: code("form"))
            specifier.setDescriptor(
                NSAppleEventDescriptor(typeCode: code(property)), forKeyword: code("seld"))
            specifier.setDescriptor(object, forKeyword: code("from"))
            guard let nested = specifier.coerce(toDescriptorType: code("obj ")) else { return nil }
            object = nested
        }
        if !properties.isEmpty { event.setParam(object, forKeyword: code("----")) }
        return event
    }
    private func exchange(_ event: NSAppleEventDescriptor) -> NSAppleEventDescriptor? {
        guard let response = transport.exchange(event),
            (response.paramDescriptor(forKeyword: code("errn"))?.int32Value ?? 0) == 0
        else { return nil }
        return response
    }
    func state(_ player: String) -> String? {
        guard
            let result = send("core", "getd", player: player, properties: ["pPlS"])?
                .paramDescriptor(
                    forKeyword: code("----"))
        else { return nil }
        switch result.enumCodeValue {
        case code("kPSP"): return "playing"
        case code("kPSp"): return "paused"
        case code("kPSS"): return "stopped"
        default: return nil
        }
    }
    func command(_ action: PlayerCommand, for player: String) -> () -> Bool {
        let operation = action == .pause ? "Paus" : "Play"
        let event = addressed(eventClass(player), operation, player: player, properties: [])
        return { [self] in
            guard let event else { return false }
            switch action {
            case .pause:
                guard intent.claimPause(player) else { return false }
                let sent = exchange(event) != nil
                if !sent { intent.cancel(player) }
                return sent
            case .play:
                tracks.removeValue(forKey: player)
                guard intent.claimResume(player) else { return false }
                trace.record(.resumeRequested)
                return exchange(event) != nil
            }
        }
    }
    private func eventClass(_ player: String) -> String {
        bundle(player) == "com.spotify.client" ? "spfy" : "hook"
    }
}
