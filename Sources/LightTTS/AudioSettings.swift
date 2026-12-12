import AppKit
import CoreAudio
import AudioToolbox
import LightTTSRuntime

final class AudioSettings: @unchecked Sendable {
    private let gate = MediaGate()
    private let sessionQueue = DispatchQueue(label: "com.lighttts.audio-session")
    private var volumeSession: OutputVolumeSession?
    private var boosted: (device: AudioDeviceID, original: Float, applied: Float)?
    private let pauseSession: MediaPauseSession
    init(media: (any MediaControlling)? = nil) {
        pauseSession = MediaPauseSession(controller: (ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] ?? "").isEmpty ? (media ?? SystemMediaController(gate: gate)) : NoopMediaController())
    }


    static func device(for uid: String, scope: AudioObjectPropertyScope) -> AudioDeviceID? {
        if uid.isEmpty { return defaultDevice(scope: scope) }
        return deviceIDs.first { InputDevice.uid(of: $0) == uid }
    }
    static var deviceIDs: [AudioDeviceID] {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size) == noErr else { return [] }
        var devices = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &devices) == noErr else { return [] }
        return Array(devices.prefix(Int(size) / MemoryLayout<AudioDeviceID>.size))
    }
    private static func defaultDevice(scope: AudioObjectPropertyScope) -> AudioDeviceID? {
        var address = AudioObjectPropertyAddress(mSelector: scope == kAudioDevicePropertyScopeInput ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var device: AudioDeviceID = 0; var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        return AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr ? device : nil
    }
    private static func volume(_ device: AudioDeviceID, scope: AudioObjectPropertyScope, set: Float32? = nil) -> Float32? {
        for element: AudioObjectPropertyElement in [0, 1] {
            var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar, mScope: scope, mElement: element)
            guard AudioObjectHasProperty(device, &address) else { continue }
            var value = set ?? 0; var size = UInt32(MemoryLayout<Float32>.size)
            let status = set == nil ? AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) : AudioObjectSetPropertyData(device, &address, 0, nil, size, &value)
            if status == noErr { return value }
        }
        return nil
    }
    fileprivate static func outputVolumes(_ device: AudioDeviceID) -> [(AudioObjectPropertyElement, Float32)] {
        func read(_ element: AudioObjectPropertyElement) -> Float32? {
            var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar, mScope: kAudioDevicePropertyScopeOutput, mElement: element)
            var settable: DarwinBoolean = false
            guard AudioObjectHasProperty(device, &address), AudioObjectIsPropertySettable(device, &address, &settable) == noErr, settable.boolValue else { return nil }
            var value: Float32 = 0, size = UInt32(MemoryLayout<Float32>.size)
            return AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr ? value : nil
        }
        if let master = read(0) { return [(0, master)] }
        return [1, 2].compactMap { element in read(element).map { (element, $0) } }
    }
    fileprivate static func setOutputVolume(_ device: AudioDeviceID, element: AudioObjectPropertyElement, value: Float32) {
        var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar, mScope: kAudioDevicePropertyScopeOutput, mElement: element)
        var value = value
        _ = AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &value)
    }
    func begin(completion: @escaping @Sendable (String?) -> Void) {
        begin(options: nil, completion: completion)
    }
    func begin(options: DuckingOptions?, completion: @escaping @Sendable (String?) -> Void) {
        let token = gate.start()
        sessionQueue.async { [self] in
            guard gate.isCurrent(token) else { return }
            gate.setOperation(token)
            let warning = beginSession(options: options)
            if !gate.isCurrent(token) { endSession() } else { completion(warning) }
        }
    }
    private func beginSession(options: DuckingOptions?) -> String? {
        let defaults = UserDefaults.standard
        let testAudio = !(ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] ?? "").isEmpty
        if !testAudio, options?.increaseMicrophoneVolume ?? defaults.bool(forKey: "increaseMicVolume"),
           let input = options?.inputDevice ?? Self.device(for: defaults.string(forKey: "inputDeviceUID") ?? "", scope: kAudioDevicePropertyScopeInput),
           let original = Self.volume(input, scope: kAudioDevicePropertyScopeInput), original < 1,
           Self.volume(input, scope: kAudioDevicePropertyScopeInput, set: 1) != nil,
           let applied = Self.volume(input, scope: kAudioDevicePropertyScopeInput), applied == 1 {
            boosted = (input, original, applied)
        }
        let mode: String
        switch options?.mode {
        case .pause: mode = "Pause"
        case .mute: mode = "Mute"
        case .lower: mode = "Lower"
        case .none?: mode = "None"
        case nil: mode = defaults.string(forKey: "recordingSound") ?? "Pause"
        }
        if mode == "Pause" {
            Diagnostics.shared.record(.pauseRequested)
            do { try pauseSession.begin() }
            catch {
                Diagnostics.shared.record(.pauseUnconfirmed)
                let muted = !testAudio && applyOutputVolume(factor: 0)
                return muted ? "Pause unconfirmed. Output muted for this recording." : "Could not verify pause or mute. Check Automation permission."
            }
        }
        if ["Mute", "Lower"].contains(mode), !testAudio, !applyOutputVolume(factor: mode == "Mute" ? 0 : 0.3) {
            return "Could not verify output volume."
        }
        return nil
    }
    private func applyOutputVolume(factor: Float) -> Bool {
        guard gate.operationIsActive(), let device = Self.defaultDevice(scope: kAudioDevicePropertyScopeOutput) else { return false }
        let session = OutputVolumeSession(controller: SystemOutputVolume(device: device))
        volumeSession = session
        let observed = session.begin(factor: factor)
        Diagnostics.shared.record(observed ? .volumeChanged : .volumeUnconfirmed)
        return observed
    }
    func end() {
        let token = gate.stop()
        sessionQueue.async { [self] in gate.setOperation(token); endSession() }
    }
    private func endSession() {
        switch volumeSession?.end() {
        case .restored: Diagnostics.shared.record(.volumeRestored)
        case .userAdjusted: Diagnostics.shared.record(.volumeAdjusted)
        case .unconfirmed: Diagnostics.shared.record(.volumeUnconfirmed)
        case .unchanged, nil: break
        }
        volumeSession = nil
        if let boosted, Self.volume(boosted.device, scope: kAudioDevicePropertyScopeInput) == boosted.applied {
            _ = Self.volume(boosted.device, scope: kAudioDevicePropertyScopeInput, set: boosted.original)
        }
        boosted = nil
        pauseSession.end()
    }
    func waitForRestoration() async {
        await withCheckedContinuation { continuation in sessionQueue.async { continuation.resume() } }
    }
    static func cue(start: Bool) {
        guard (ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] ?? "").isEmpty else { return }
        let defaults = UserDefaults.standard
        let style = defaults.string(forKey: "soundEffects") ?? "Classic"
        guard style != "Off", let sound = NSSound(named: NSSound.Name(style == "Simple" ? "Tink" : (start ? "Glass" : "Pop"))) else { return }
        sound.volume = Float(defaults.object(forKey: "soundVolume") as? Double ?? 0.8); sound.play()
    }
}

private struct SystemOutputVolume: OutputVolumeControlling {
    let device: AudioDeviceID
    func volumes() -> [(UInt32, Float)] { AudioSettings.outputVolumes(device) }
    func setVolume(_ value: Float, channel: UInt32) { AudioSettings.setOutputVolume(device, element: channel, value: value) }
}
// MediaRemote provides the system media-key target without Apple Events.
private final class SystemMediaController: MediaControlling {
    let gate: MediaGate
    private let intent = MediaIntentTracker()
    private lazy var players = SystemPlayerController()
    private lazy var playerFallback: PlayerMediaController = {
        let controller = PlayerMediaController(players: players, gate: gate) { Thread.sleep(forTimeInterval: 0.05) }
        controller.onUnconfirmedResume = { Diagnostics.shared.record(.resumeUnconfirmed) }
        controller.onObservedResume = { Diagnostics.shared.record(.resumeObserved) }
        return controller
    }()
    private var observers: [NSObjectProtocol] = []
    private static let framework = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_LAZY)
    private typealias IsPlaying = @convention(c) (DispatchQueue, @escaping @convention(block) (Bool) -> Void) -> Void
    private typealias GetClient = @convention(c) (DispatchQueue, @escaping @convention(block) (UnsafeRawPointer?) -> Void) -> Void
    private typealias GetBundle = @convention(c) (UnsafeRawPointer) -> Unmanaged<CFString>?
    private typealias SendCommand = @convention(c) (UInt32, CFDictionary?) -> Bool
    private typealias RegisterNotifications = @convention(c) (DispatchQueue) -> Void
    init(gate: MediaGate) { self.gate = gate }
    private func observeNowPlaying() {
        guard observers.isEmpty else { return }
        guard let handle = Self.framework, let symbol = dlsym(handle, "MRMediaRemoteRegisterForNowPlayingNotifications") else { return }
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: Notification.Name("kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification"), object: nil, queue: nil) { [intent] notification in
            intent.playbackChanged(notification.userInfo?["kMRMediaRemoteNowPlayingApplicationIsPlayingUserInfoKey"] as? Bool)
        })
        observers.append(center.addObserver(forName: Notification.Name("kMRMediaRemoteNowPlayingApplicationDidChangeNotification"), object: nil, queue: nil) { [intent] _ in
            intent.playerChanged()
        })
        unsafeBitCast(symbol, to: RegisterNotifications.self)(DispatchQueue.global())
    }
    deinit { for observer in observers { NotificationCenter.default.removeObserver(observer) } }
    private func target() -> String? {
        guard let handle = Self.framework,
              let querySymbol = dlsym(handle, "MRMediaRemoteGetNowPlayingClient"),
              let bundleSymbol = dlsym(handle, "MRNowPlayingClientGetBundleIdentifier") else { return nil }
        let query = unsafeBitCast(querySymbol, to: GetClient.self)
        let bundle = unsafeBitCast(bundleSymbol, to: GetBundle.self)
        let semaphore = DispatchSemaphore(value: 0), lock = NSLock()
        var identity: String?
        query(DispatchQueue.global()) { client in
            if let client, let identifier = bundle(client)?.takeUnretainedValue() as String?, !identifier.isEmpty {
                lock.lock(); identity = identifier; lock.unlock()
            }
            semaphore.signal()
        }
        guard semaphore.wait(timeout: .now() + 1) == .success else { return nil }
        lock.lock(); defer { lock.unlock() }; return identity
    }
    private func isPlaying() -> Bool? {
        guard let handle = Self.framework, let symbol = dlsym(handle, "MRMediaRemoteGetNowPlayingApplicationIsPlaying") else { return nil }
        let query = unsafeBitCast(symbol, to: IsPlaying.self)
        let semaphore = DispatchSemaphore(value: 0), lock = NSLock()
        var playing = false
        query(DispatchQueue.global()) { value in lock.lock(); playing = value; lock.unlock(); semaphore.signal() }
        guard semaphore.wait(timeout: .now() + 1) == .success else { return nil }
        lock.lock(); defer { lock.unlock() }; return playing
    }
    private func send(_ command: UInt32) -> Bool {
        guard let handle = Self.framework, let symbol = dlsym(handle, "MRMediaRemoteSendCommand") else { return false }
        return unsafeBitCast(symbol, to: SendCommand.self)(command, nil)
    }
    private func processIdentity(_ bundle: String) -> [String]? {
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundle)
        guard apps.count == 1, let app = apps.first, let launch = app.launchDate else { return nil }
        return [bundle, String(app.processIdentifier), String(launch.timeIntervalSince1970)]
    }
    private enum NowPlaying { case unavailable, idle, player(bundle: String, pid: String, playing: Bool) }
    private static let nowPlayingScript = """
        ObjC.import('Foundation');
        $.NSBundle.bundleWithPath('/System/Library/PrivateFrameworks/MediaRemote.framework/').load;
        const R = $.NSClassFromString('MRNowPlayingRequest');
        const path = R.localNowPlayingPlayerPath;
        const client = (!path || path.isNil()) ? null : path.client;
        (!client || client.isNil()) ? '{}' : JSON.stringify({
            playing: R.localIsPlaying === true,
            bundle: ObjC.unwrap(client.parentApplicationBundleIdentifier) || ObjC.unwrap(client.bundleIdentifier) || '',
            pid: client.processIdentifier
        });
        """
    private func scriptedNowPlaying() -> NowPlaying {
        let process = Process(), output = Pipe(), done = DispatchSemaphore(value: 0)
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-l", "JavaScript", "-e", Self.nowPlayingScript]
        process.standardOutput = output; process.standardError = FileHandle.nullDevice
        process.terminationHandler = { _ in done.signal() }
        do { try process.run() } catch { return .unavailable }
        guard done.wait(timeout: .now() + 2) == .success else { process.terminate(); return .unavailable }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        guard process.terminationStatus == 0,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return .unavailable }
        guard let bundle = json["bundle"] as? String, !bundle.isEmpty, let pid = json["pid"] as? NSNumber else { return .idle }
        return .player(bundle: bundle, pid: pid.stringValue, playing: json["playing"] as? Bool == true)
    }
    func pausePlaying() throws -> [String] {
        // Address Music and Spotify by launch identity. Never toggle playback on an
        // unknown target, even when the system declines Now Playing access.
        if !players.runningPlayers().isEmpty {
            let paused = try playerFallback.pausePlaying()
            if !paused.isEmpty {
                Diagnostics.shared.record(.pauseObserved)
                return paused
            }
        }
        observeNowPlaying()
        guard let bundle = target(), let playing = isPlaying() else {
            switch scriptedNowPlaying() {
            case .idle, .player(_, _, false): return []
            case .unavailable, .player(_, _, true): throw PlayerPauseError(paused: [])
            }
        }
        guard playing else { return [] }
        guard let identity = processIdentity(bundle), target() == bundle else {
            throw PlayerPauseError(paused: [])
        }
        intent.begin()
        guard gate.ifActive({ send(1) }) else {
            intent.cancel()
            throw PlayerPauseError(paused: [])
        }
        for attempt in 0..<3 {
            if attempt > 0 { Thread.sleep(forTimeInterval: 0.06) }
            guard target() == bundle, processIdentity(bundle) == identity else { break }
            if isPlaying() == false {
                Diagnostics.shared.record(.pauseObserved)
                return identity
            }
        }
        intent.cancel()
        throw PlayerPauseError(paused: [])
    }
    func resume(_ players: [String]) -> [String] {
        guard !players.isEmpty else { return [] }
        if players[0].contains("|") { return playerFallback.resume(players) }
        guard players.count == 3, let identity = players.first else { intent.cancel(); return [] }
        guard gate.operationIsStopped() else { return players }
        guard target() == identity, processIdentity(identity) == players, isPlaying() == false,
              target() == identity, processIdentity(identity) == players else { intent.cancel(); return [] }
        let sent = intent.finish {
            guard gate.operationIsStopped() else { return false }
            Diagnostics.shared.record(.resumeRequested)
            return send(0)
        }
        if sent {
            let observed = target() == identity && processIdentity(identity) == players && isPlaying() == true
            Diagnostics.shared.record(observed ? .resumeObserved : .resumeUnconfirmed)
        }
        if !sent && !gate.operationIsStopped() && intent.isValid() { return players }
        intent.cancel()
        return []
    }
}


enum AutomationPlayers {
    static let supported = [("Music", "com.apple.Music"), ("Spotify", "com.spotify.client")]
    static func requestRunning() {
        let bundles = supported.map(\.1).filter { !NSRunningApplication.runningApplications(withBundleIdentifier: $0).isEmpty }
        DispatchQueue.global(qos: .userInitiated).async {
            for bundle in bundles {
                let target = NSAppleEventDescriptor(bundleIdentifier: bundle)
                _ = AEDeterminePermissionToAutomateTarget(target.aeDesc, typeWildCard, typeWildCard, true)
            }
            DispatchQueue.main.async { NotificationCenter.default.post(name: .automationPermissionChanged, object: nil) }
        }
    }
}
extension Notification.Name { static let automationPermissionChanged = Notification.Name("LightTTSAutomationPermissionChanged") }

private final class SystemPlayerController: PlayerControlling {
    private let intent = PlayerIntentTracker()
    private var observers: [NSObjectProtocol] = []
    init() {
        for (name, bundle) in [("com.apple.Music.playerInfo", "com.apple.Music"), ("com.spotify.client.PlaybackStateChanged", "com.spotify.client")] {
            observers.append(DistributedNotificationCenter.default().addObserver(forName: Notification.Name(name), object: nil, queue: nil) { [weak self] notification in
                guard let state = notification.userInfo?["Player State"] as? String else { return }
                self?.playbackChanged(bundle: bundle, state: state.lowercased())
            })
        }
    }
    deinit { for observer in observers { DistributedNotificationCenter.default().removeObserver(observer) } }
    private func playbackChanged(bundle: String, state: String) { intent.playbackChanged(bundle: bundle, state: state) }
    func observedPause(_ player: String) { intent.observedPause(player) }
    func ownershipValid(_ player: String) -> Bool { intent.valid(player) }
    func runningPlayers() -> [String] {
        AutomationPlayers.supported.flatMap { _, bundle in
            NSRunningApplication.runningApplications(withBundleIdentifier: bundle).compactMap { app in
                app.launchDate.map { "\(bundle)|\(app.processIdentifier)|\($0.timeIntervalSince1970)" }
            }
        }
    }
    private func bundle(_ player: String) -> String { String(player.split(separator: "|")[0]) }
    func authorized(_ player: String) -> Bool {
        let identifier = bundle(player)
        let result = PermissionResult()
        let semaphore = DispatchSemaphore(value: 0)
        DispatchQueue.global(qos: .utility).async {
            let target = NSAppleEventDescriptor(bundleIdentifier: identifier)
            result.set(AEDeterminePermissionToAutomateTarget(target.aeDesc, typeWildCard, typeWildCard, false) == noErr)
            semaphore.signal()
        }
        return semaphore.wait(timeout: .now() + 1) == .success && result.allowed
    }
    private func code(_ value: String) -> UInt32 {
        value.utf8.reduce(0) { ($0 << 8) | UInt32($1) }
    }
    private func send(_ eventClass: String, _ eventID: String, player: String, property: Bool = false) -> NSAppleEventDescriptor? {
        guard runningPlayers().contains(player), let pid = Int32(player.split(separator: "|")[1]) else { return nil }
        let target = NSAppleEventDescriptor(processIdentifier: pid)
        let event = NSAppleEventDescriptor(eventClass: code(eventClass), eventID: code(eventID), targetDescriptor: target, returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
        if property {
            let specifier = NSAppleEventDescriptor.record()
            specifier.setDescriptor(NSAppleEventDescriptor(typeCode: code("prop")), forKeyword: code("want"))
            specifier.setDescriptor(NSAppleEventDescriptor(enumCode: code("prop")), forKeyword: code("form"))
            specifier.setDescriptor(NSAppleEventDescriptor(typeCode: code("pPlS")), forKeyword: code("seld"))
            specifier.setDescriptor(NSAppleEventDescriptor.null(), forKeyword: code("from"))
            guard let object = specifier.coerce(toDescriptorType: code("obj ")) else { return nil }
            event.setParam(object, forKeyword: code("----"))
        }
        return try? event.sendEvent(options: [.waitForReply, NSAppleEventDescriptor.SendOptions(rawValue: UInt(kAEDoNotPromptForUserConsent))], timeout: 1)
    }
    func state(_ player: String) -> String? {
        guard let result = send("core", "getd", player: player, property: true)?.paramDescriptor(forKeyword: code("----")) else { return nil }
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
    func resume(_ player: String) -> Bool { Diagnostics.shared.record(.resumeRequested); return send(eventClass(player), "Play", player: player) != nil }
    private func eventClass(_ player: String) -> String { bundle(player) == "com.spotify.client" ? "spfy" : "hook" }
}

private final class PermissionResult: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false
    func set(_ allowed: Bool) { lock.lock(); value = allowed; lock.unlock() }
    var allowed: Bool { lock.lock(); defer { lock.unlock() }; return value }
}
