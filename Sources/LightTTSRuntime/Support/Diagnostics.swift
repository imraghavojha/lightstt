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
        case hostGap10ms, hostGap100ms, hostGap1s
        case inputClockGap, inputClockReset, renderOverrun, renderFailure, renderTimeout
        case conversionFailure, captureClosed, deviceStopFailed
        case warming, ready, inference, reply, engineFailure, timeout, unloaded
        case playerConsentNeeded, playerAccessDenied, playerAccessUnknown
        case pauseRequested, pauseObserved, pauseUnconfirmed, resumeRequested, resumeObserved
        case resumeUnconfirmed, playbackIdle, playbackChanged
        case volumeChanged, volumeAdjusted, volumeRestored, volumeUnconfirmed
        case clipboardRestored, clipboardSuperseded, returnWithheld, returnPosted
        case clipboardVerified, clipboardConflict, pastePosted, pasteObserved, pasteUnconfirmed
        case historySaved, historyFailed, recoveryQueued
        case popupShown, popupHidden, fileInput
    }

    /// Only this log can make an attempt token. Readback can finish after
    /// a later shortcut, or even after that later take has been delivered.
    public struct Attempt: Sendable, Hashable {
        fileprivate let serial: UInt64
    }
    private struct Entry {
        let ms: UInt64
        let event: Event
        let attempt: Attempt?
    }
    private struct ExportEntry: Encodable {
        let ms: UInt64
        let event: Event
    }
    private struct Report: Encodable {
        let schema = 5
        let wrapped: Bool
        let version: String
        let build: String
        let revision: String?
        let events: [ExportEntry]
        let takes: [UInt8]
    }
    private let lock = NSLock()
    private let start = DispatchTime.now().uptimeNanoseconds
    private var entries: [Entry] = []
    private var sequence: UInt64 = 0
    private var active: UInt64 = 0
    private var receiver: (any Receiver)?
    private var aliases = [Alias: UInt32]()
    private var next = 0
    private var wrapped = false
    private var signals = 0
    private let capacity = 128

    public init() {}

    public func attach(_ sink: (any Receiver)?) {
        lock.withLock {
            receiver = sink
            aliases.removeAll(keepingCapacity: false)
        }
    }

    public func detach(shutdown: Bool) {
        lock.withLock {
            receiver?.enqueue(Observation(step: shutdown ? .shutdown : .traceStopped, take: 0))
            receiver = nil
            aliases.removeAll(keepingCapacity: false)
        }
    }

    public var tracing: Bool { lock.withLock { receiver != nil } }

    /// Capture ownership before queuing work. An idle operation must not
    /// acquire a subsequent take when its completion finally arrives.
    public func context() -> Attempt { lock.withLock { Attempt(serial: active) } }
    public static let outsideTake = Attempt(serial: 0)

    public func trace(
        _ step: Step, value: Value? = nil, attempt: Attempt? = nil
    ) {
        lock.withLock {
            receiver?.enqueue(
                Observation(step: step, take: attempt?.serial ?? active, value: value?.number))
            if step == .phaseIdle { active = 0 }
        }
    }

    public func identify(
        _ step: Step, _ key: @autoclosure () -> Alias, attempt: Attempt? = nil
    ) {
        lock.withLock {
            guard let receiver else { return }
            let identity = key()
            if aliases[identity] == nil && aliases.count < 128 {
                aliases[identity] = UInt32(aliases.count + 1)
            }
            // Zero means the identifier budget was exhausted, never a match.
            receiver.enqueue(
                Observation(
                    step: step, take: attempt?.serial ?? active, value: aliases[identity] ?? 0))
        }
    }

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

    public func currentAttempt() -> Attempt {
        lock.withLock { Attempt(serial: sequence) }
    }

    public func record(_ event: Event, attempt: Attempt? = nil) {
        lock.lock()
        defer { lock.unlock() }
        if event == .start {
            sequence &+= 1
            active = sequence
        }
        receiver?.enqueue(Observation(event: event, take: attempt?.serial ?? active))
        let tag: Attempt?
        if event.linksDelivery {
            tag = attempt ?? Attempt(serial: sequence)
        } else if event.linksPlayback {
            tag = attempt
        } else {
            tag = nil
        }
        let entry = Entry(
            ms: (DispatchTime.now().uptimeNanoseconds - start) / 1_000_000, event: event,
            attempt: tag)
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
        // Numbers are local to this export. Neither the process-wide count
        // nor a persistent identifier can escape the ring.
        var numbers: [Attempt: UInt8] = [:]
        var takes = [UInt8]()
        let events = snapshot.map { entry -> ExportEntry in
            let number = entry.attempt.map { key -> UInt8 in
                if let known = numbers[key] { return known }
                let n = UInt8(numbers.count + 1)
                numbers[key] = n
                return n
            }
            takes.append(number ?? 0)
            return ExportEntry(ms: entry.ms, event: entry.event)
        }
        let report = Report(
            wrapped: truncated, version: version("CFBundleShortVersionString"),
            build: version("CFBundleVersion"),
            revision: revision.flatMap { value in
                value.count == 12 && value.allSatisfy { $0.isASCII && $0.isHexDigit } ? value : nil
            },
            events: events, takes: takes)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(report)
    }
}

extension Diagnostics.Event {
    // Only attach a number if the emitter owns this take. Background work
    // such as a Library write may belong to an earlier or imported recording.
    var linksPlayback: Bool {
        switch self {
        case .pauseRequested, .pauseObserved, .pauseUnconfirmed,
            .playerConsentNeeded, .playerAccessDenied, .playerAccessUnknown,
            .resumeRequested, .resumeObserved, .resumeUnconfirmed,
            .playbackIdle, .playbackChanged, .volumeWatchUnavailable,
            .volumeChanged, .volumeAdjusted, .volumeRestored, .volumeUnconfirmed:
            return true
        default: return false
        }
    }

    var linksDelivery: Bool {
        switch self {
        case .start, .stop, .deliveryClaimed, .submitted, .historyOnly,
            .pastePosted, .pasteObserved, .pasteUnconfirmed, .returnPosted, .returnWithheld:
            return true
        default: return false
        }
    }
}
