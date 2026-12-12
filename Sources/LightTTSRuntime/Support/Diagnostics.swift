import Foundation

/// Closed fields keep native errors, identifiers and user content out of exports.
public final class Diagnostics: @unchecked Sendable {
    public static let shared = Diagnostics()
    public enum Event: String, Codable, Sendable {
        case togglePressed, pushPressed, pushReleased, mousePressed, mouseReleased, cancelPressed,
            contactReleased
        case modelChanged, modelDeferred, inputChanged, spaceChanged
        case captureLive, draining, modelWait, modelAvailable, deliveryClaimed
        case submitted, historyOnly, dismissed, incomplete, noSpeech, closing
        case start, permissionDenied, pinned, followingDefault, routeVerified, routeFailed
        case routeRetry, routeWatchUnavailable, volumeWatchUnavailable
        case waiting, silent, receiving, inputStalled, disconnected, stop, cancel, failure
        case inputClockGap, inputClockReset, renderOverrun, renderFailure, renderTimeout
        case conversionFailure, captureClosed, deviceStopFailed
        case warming, ready, inference, reply, engineFailure, timeout, unloaded
        case pauseRequested, pauseObserved, pauseUnconfirmed, resumeRequested, resumeObserved
        case resumeUnconfirmed, playbackIdle, playbackChanged
        case volumeChanged, volumeAdjusted, volumeRestored, volumeUnconfirmed
        case clipboardRestored, clipboardSuperseded, returnWithheld, returnPosted
        case clipboardVerified, clipboardConflict, pastePosted, pasteObserved, pasteUnconfirmed
        case historySaved, historyFailed, recoveryQueued
        case popupShown, popupHidden, fileInput
    }

    private struct Entry: Codable {
        let ms: UInt64
        let event: Event
    }
    private struct Report: Encodable {
        let schema = 3
        let wrapped: Bool
        let version: String
        let build: String
        let revision: String?
        let events: [Entry]
    }
    private let lock = NSLock()
    private let start = DispatchTime.now().uptimeNanoseconds
    private var entries: [Entry] = []
    private var next = 0
    private var wrapped = false
    private var signals = 0
    private let capacity = 128

    public init() {}

    public func observe(_ shortcut: ShortcutEvent) {
        switch shortcut {
        case .toggle: record(.togglePressed)
        case .pushDown: record(.pushPressed)
        case .pushUp: record(.pushReleased)
        case .mouseDown: record(.mousePressed)
        case .mouseUp: record(.mouseReleased)
        case .cancel: record(.cancelPressed)
        }
    }

    public func record(_ event: Event) {
        lock.lock()
        defer { lock.unlock() }
        let entry = Entry(
            ms: (DispatchTime.now().uptimeNanoseconds - start) / 1_000_000, event: event)
        // A noisy level crossing can otherwise evict the entire activation
        // in seconds. Retain the first two transitions and the latest state.
        if event == .silent || event == .receiving {
            if signals == 3 {
                let last = next == 0 ? entries.count - 1 : next - 1
                entries[last] = entry
                return
            }
            signals += 1
        } else {
            signals = 0
        }
        if entries.count < capacity {
            entries.append(entry)
        } else {
            wrapped = true
            entries[next] = entry
            next = (next + 1) % capacity
        }
    }

    public func export() throws -> Data {
        lock.lock()
        let truncated = wrapped
        let snapshot = Array(entries[next...] + entries[..<next])
        lock.unlock()
        func version(_ key: String) -> String {
            guard let text = Bundle.main.object(forInfoDictionaryKey: key) as? String,
                !text.isEmpty, text.utf8.count <= 32,
                text.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == ".") })
            else { return "0" }
            return text
        }
        let revision = Bundle.main.object(forInfoDictionaryKey: "LightTTSRevision") as? String
        let report = Report(
            wrapped: truncated, version: version("CFBundleShortVersionString"),
            build: version("CFBundleVersion"),
            revision: revision.flatMap { value in
                value.count == 12 && value.allSatisfy { $0.isASCII && $0.isHexDigit } ? value : nil
            },
            events: snapshot)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(report)
    }
}
