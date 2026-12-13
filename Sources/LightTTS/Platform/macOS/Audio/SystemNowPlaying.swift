import AppKit
import LightTTSRuntime

/// Optional native media-key service. A missing symbol or callback is an unknown result.
final class SystemNowPlaying: NowPlayingClient {
    private var mediaKeyState: Bool?

    func snapshot() -> PlayerSnapshot {
        mediaKeyState = nil
        guard let bundle = target() else {
            let result = MediaKeyPlayback.snapshot(identity: processIdentity)
            if case .player(_, let playing) = result { mediaKeyState = playing }
            return result
        }
        guard let identity = processIdentity(bundle),
            let playing = isPlaying()
        else { return .unavailable }
        let result = item(process: identity, playing: playing)
        guard target() == bundle, processIdentity(bundle) == identity else { return .unavailable }
        return result
    }

    private var observers: [NSObjectProtocol] = []
    private static let framework = dlopen(
        "/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_LAZY)
    private typealias Status = @convention(block) (Bool) -> Void
    private typealias Client = @convention(block) (UnsafeRawPointer?) -> Void
    private typealias IsPlaying = @convention(c) (DispatchQueue, @escaping Status) -> Void
    private typealias GetClient = @convention(c) (DispatchQueue, @escaping Client) -> Void
    private typealias GetBundle = @convention(c) (UnsafeRawPointer) -> Unmanaged<CFString>?
    private typealias SendCommand = @convention(c) (UInt32, CFDictionary?) -> Bool
    private typealias RegisterNotifications = @convention(c) (DispatchQueue) -> Void
    private typealias UnregisterNotifications = @convention(c) () -> Void
    func subscribe(_ intent: MediaIntentTracker) -> Bool {
        guard observers.isEmpty else { return true }
        guard let handle = Self.framework,
            let symbol = dlsym(handle, "MRMediaRemoteRegisterForNowPlayingNotifications"),
            dlsym(handle, "MRMediaRemoteUnregisterForNowPlayingNotifications") != nil
        else { return false }
        let center = NotificationCenter.default
        observers.append(
            center.addObserver(
                forName: Notification.Name(
                    "kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification"),
                object: nil, queue: nil
            ) { [intent] notification in
                intent.playbackChanged(
                    notification.userInfo?[
                        "kMRMediaRemoteNowPlayingApplicationIsPlayingUserInfoKey"] as? Bool)
            })
        observers.append(
            center.addObserver(
                forName: Notification.Name(
                    "kMRMediaRemoteNowPlayingApplicationDidChangeNotification"), object: nil,
                queue: nil
            ) { [intent] _ in
                intent.playerChanged()
            })
        unsafeBitCast(symbol, to: RegisterNotifications.self)(DispatchQueue.global())
        return true
    }
    func detach() {
        guard !observers.isEmpty else { return }
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers.removeAll()
        if let handle = Self.framework,
            let symbol = dlsym(handle, "MRMediaRemoteUnregisterForNowPlayingNotifications")
        {
            unsafeBitCast(symbol, to: UnregisterNotifications.self)()
        }
    }
    deinit { detach() }
    private func target() -> String? {
        guard let handle = Self.framework,
            let querySymbol = dlsym(handle, "MRMediaRemoteGetNowPlayingClient"),
            let bundleSymbol = dlsym(handle, "MRNowPlayingClientGetBundleIdentifier")
        else { return nil }
        let query = unsafeBitCast(querySymbol, to: GetClient.self)
        let bundle = unsafeBitCast(bundleSymbol, to: GetBundle.self)
        let semaphore = DispatchSemaphore(value: 0)
        let lock = NSLock()
        var identity: String?
        query(DispatchQueue.global()) { client in
            if let client, let identifier = bundle(client)?.takeUnretainedValue() as String?,
                !identifier.isEmpty
            {
                lock.lock()
                identity = identifier
                lock.unlock()
            }
            semaphore.signal()
        }
        guard semaphore.wait(timeout: .now() + 0.18) == .success else { return nil }
        lock.lock()
        defer { lock.unlock() }
        return identity
    }
    private typealias Information = @convention(block) (NSDictionary?) -> Void
    private typealias GetInfo = @convention(c) (DispatchQueue, @escaping Information) -> Void
    private func item(process: [String], playing: Bool) -> PlayerSnapshot {
        guard let handle = Self.framework,
            let symbol = dlsym(handle, "MRMediaRemoteGetNowPlayingInfo")
        else { return .unavailable }
        let query = unsafeBitCast(symbol, to: GetInfo.self)
        let semaphore = DispatchSemaphore(value: 0)
        let lock = NSLock()
        var result = PlayerSnapshot.unavailable
        query(DispatchQueue.global()) { info in
            let snapshot = PlayerSnapshot.readback(
                process: process, playing: playing, metadata: info)
            lock.withLock { result = snapshot }
            semaphore.signal()
        }
        guard semaphore.wait(timeout: .now() + 0.18) == .success else { return .unavailable }
        return lock.withLock { result }
    }

    private func isPlaying() -> Bool? {
        guard let handle = Self.framework,
            let symbol = dlsym(handle, "MRMediaRemoteGetNowPlayingApplicationIsPlaying")
        else { return nil }
        let query = unsafeBitCast(symbol, to: IsPlaying.self)
        let semaphore = DispatchSemaphore(value: 0)
        let lock = NSLock()
        var playing = false
        query(DispatchQueue.global()) { value in
            lock.lock()
            playing = value
            lock.unlock()
            semaphore.signal()
        }
        guard semaphore.wait(timeout: .now() + 0.18) == .success else { return nil }
        lock.lock()
        defer { lock.unlock() }
        return playing
    }
    func send(play: Bool) -> Bool {
        if let playing = mediaKeyState {
            mediaKeyState = nil
            return playing != play && MediaKeyPlayback.toggle()
        }
        guard let handle = Self.framework, let symbol = dlsym(handle, "MRMediaRemoteSendCommand")
        else { return false }
        return unsafeBitCast(symbol, to: SendCommand.self)(play ? 0 : 1, nil)
    }
    private func processIdentity(_ bundle: String) -> [String]? {
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundle)
        guard apps.count == 1, let app = apps.first, let launch = PlayerIdentity.token(for: app)
        else { return nil }
        return [bundle, String(app.processIdentifier), launch]
    }
}
