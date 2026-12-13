import AppKit

/// Some macOS versions return no Now Playing client to the app. Use the
/// system script host only for readback. RemotePlayback still verifies the
/// same process, item and state twice before authorizing a media key.
enum MediaKeyPlayback {
    private static let script = """
        ObjC.import('Foundation');
        $.NSBundle.bundleWithPath('/System/Library/PrivateFrameworks/MediaRemote.framework/').load;
        const request = $.NSClassFromString('MRNowPlayingRequest');
        const path = request.localNowPlayingPlayerPath;
        const client = (!path || path.isNil()) ? null : path.client;
        const item = request.localNowPlayingItem;
        (!client || client.isNil()) ? '{}' : JSON.stringify({
            playing: request.localIsPlaying,
            bundle: ObjC.unwrap(client.parentApplicationBundleIdentifier) || ObjC.unwrap(client.bundleIdentifier),
            pid: client.processIdentifier,
            item: (!item || item.isNil()) ? '' : ObjC.unwrap(item.identifier)
        });
        """

    private struct State: Decodable {
        let bundle: String
        let pid: Int32
        let playing: Bool
        let item: String
    }

    static func decode(_ data: Data, identity: (String) -> [String]?) -> PlayerSnapshot {
        guard let state = try? JSONDecoder().decode(State.self, from: data),
            !state.bundle.isEmpty, state.pid > 0, let process = identity(state.bundle)
        else { return .unavailable }
        return PlayerSnapshot.readback(
            process: process + ["media-key", String(state.pid)], playing: state.playing,
            metadata: ["kMRMediaRemoteNowPlayingInfoContentItemIdentifier": state.item])
    }

    static func snapshot(identity: (String) -> [String]?) -> PlayerSnapshot {
        let process = Process()
        let pipe = Pipe()
        let done = DispatchSemaphore(value: 0)
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-l", "JavaScript", "-e", script]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        process.terminationHandler = { _ in done.signal() }
        do { try process.run() } catch { return .unavailable }
        guard done.wait(timeout: .now() + 0.5) == .success else {
            if process.isRunning { process.terminate() }
            return .unavailable
        }
        guard process.terminationStatus == 0 else { return .unavailable }
        return decode(pipe.fileHandleForReading.readDataToEndOfFile(), identity: identity)
    }

    static func toggle() -> Bool {
        guard AXIsProcessTrusted() else { return false }
        func key(_ down: Bool) -> CGEvent? {
            let flags = down ? 0xa00 : 0xb00
            return NSEvent.otherEvent(
                with: .systemDefined, location: .zero,
                modifierFlags: .init(rawValue: UInt(flags)),
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0, context: nil,
                subtype: 8, data1: (Int(NX_KEYTYPE_PLAY) << 16) | flags, data2: -1
            )?.cgEvent
        }
        guard let down = key(true), let up = key(false) else { return false }
        down.post(tap: .cgSessionEventTap)
        usleep(30_000)
        up.post(tap: .cgSessionEventTap)
        return true
    }
}
