import Foundation

/// Closed fields keep native errors, identifiers and user content out of exports.
public final class Diagnostics: @unchecked Sendable {
    public static let shared = Diagnostics()
    public enum Event: String, Codable, Sendable {
        case start, permissionDenied, pinned, followingDefault, routeVerified, routeFailed
        case routeRetry, routeWatchUnavailable, volumeWatchUnavailable
        case waiting, silent, receiving, inputStalled, disconnected, stop, cancel, failure
        case inputClockGap, inputClockReset, renderOverrun, renderFailure, renderTimeout
        case conversionFailure, captureClosed, deviceStopFailed
        case warming, ready, inference, reply, engineFailure, timeout, unloaded
        case pauseRequested, pauseObserved, pauseUnconfirmed, resumeRequested, resumeObserved
        case resumeUnconfirmed, playbackIdle, playbackChanged
        case volumeChanged, volumeAdjusted, volumeRestored, volumeUnconfirmed
        case clipboardRestored, clipboardSuperseded
        case clipboardVerified, clipboardConflict, pastePosted, pasteObserved, pasteUnconfirmed
        case historySaved, historyFailed, recoveryQueued
        case popupShown, popupHidden, fileInput
    }

    private struct Entry: Codable {
        let ms: UInt64
        let event: Event
    }
    private struct Report: Encodable {
        let schema = 2
        let version: String
        let build: String
        let revision: String?
        let events: [Entry]
    }
    private let lock = NSLock()
    private let start = DispatchTime.now().uptimeNanoseconds
    private var entries: [Entry] = []
    private var next = 0
    private let capacity = 128

    public init() {}

    public func record(_ event: Event) {
        lock.lock()
        defer { lock.unlock() }
        let entry = Entry(
            ms: (DispatchTime.now().uptimeNanoseconds - start) / 1_000_000, event: event)
        if entries.count < capacity {
            entries.append(entry)
        } else {
            entries[next] = entry
            next = (next + 1) % capacity
        }
    }

    public func export() throws -> Data {
        lock.lock()
        let snapshot = Array(entries[next...] + entries[..<next])
        lock.unlock()
        func version(_ key: String) -> String {
            guard let text = Bundle.main.object(forInfoDictionaryKey: key) as? String,
                text.count <= 32, text.allSatisfy({ $0.isNumber || $0 == "." })
            else { return "0" }
            return text
        }
        let revision = Bundle.main.object(forInfoDictionaryKey: "LightTTSRevision") as? String
        let report = Report(
            version: version("CFBundleShortVersionString"), build: version("CFBundleVersion"),
            revision: revision.flatMap { value in
                value.count == 12 && value.allSatisfy { $0.isASCII && $0.isHexDigit } ? value : nil
            },
            events: snapshot)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(report)
    }
}
