import Foundation
import LightTTSRuntime

// Keys in this file are the complete on-disk protocol. The exporter decodes
// and re-encodes it, never copying arbitrary bytes from the log directory.
enum TraceName: Codable, Equatable, Sendable {
    case event(Diagnostics.Event)
    case step(Diagnostics.Step)

    init(from decoder: Decoder) throws {
        let name = try decoder.singleValueContainer().decode(String.self)
        if let event = Diagnostics.Event(rawValue: name) {
            self = .event(event)
        } else if let step = Diagnostics.Step(rawValue: name) {
            self = .step(step)
        } else {
            throw TraceFailure.invalid
        }
    }

    func encode(to encoder: Encoder) throws {
        var value = encoder.singleValueContainer()
        switch self {
        case .event(let event): try value.encode(event.rawValue)
        case .step(let step): try value.encode(step.rawValue)
        }
    }

    var resourceBoundary: Bool {
        switch self {
        case .step(.launch), .step(.traceEnabled), .step(.traceStopped), .step(.shutdown),
            .step(.helperSpawned), .step(.helperStopping), .step(.helperExited),
            .step(.helperExitUnexpected), .step(.processSample), .step(.sleep), .step(.wake),
            .event(.start), .event(.captureLive), .event(.stop), .event(.cancel),
            .event(.ready), .event(.inference), .event(.reply), .event(.failure),
            .event(.pasteObserved), .event(.pasteUnconfirmed), .event(.historySaved),
            .event(.historyFailed), .event(.unloaded):
            return true
        default: return false
        }
    }

    enum Burst { case signal, routeNotice, routeMatch, position }

    var burst: Burst? {
        switch self {
        case .event(.receiving), .event(.silent): return .signal
        case .step(.routeNotice): return .routeNotice
        case .step(.routeMatches): return .routeMatch
        case .step(.popupRepositioned): return .position
        default: return nil
        }
    }
}

enum TraceFailure: Error { case unavailable, invalid, tooLarge, destination }

struct TraceBuild: Codable, Sendable {
    let version: [UInt16]
    let build: UInt32
    let revision: UInt64
    let os: [UInt16]

    init(bundle: Bundle = .main) {
        func field(_ key: String) -> String {
            bundle.object(forInfoDictionaryKey: key) as? String ?? ""
        }
        version = field("CFBundleShortVersionString").split(separator: ".").prefix(3)
            .compactMap { UInt16($0) }
        build = UInt32(field("CFBundleVersion")) ?? 0
        let hash = field("LightTTSRevision")
        revision = hash.count == 12 ? UInt64(hash, radix: 16) ?? 0 : 0
        let system = ProcessInfo.processInfo.operatingSystemVersion
        os = [system.majorVersion, system.minorVersion, system.patchVersion].map {
            UInt16(clamping: $0)
        }
    }
}

/// One row per process. Zero is the app and positive numbers are short-lived
/// worker ordinals. An inaccessible process has no counters, never zero usage.
struct TraceUsage: Codable, Sendable {
    struct Counters: Codable, Sendable {
        let cpuUS: UInt64
        let footprint: UInt64
        let peak: UInt64
        let resident: UInt64
        let readBytes: UInt64
        let writtenBytes: UInt64
        let wakeups: UInt64
        let idleWakeups: UInt64
        let energyNJ: UInt64
    }
    let worker: UInt32
    let counters: Counters?
}

struct TraceReading: Codable, Sendable {
    let sampledUS: UInt64
    let processes: [TraceUsage]
    let omitted: Int
}

/// All intervals use a monotonic clock. wallMS is for finding the incident
/// on the user's calendar and may jump on sleep or a clock correction.
struct TraceRecord: Codable, Sendable {
    let schema: UInt8
    let session: UInt64
    let seq: UInt64
    let wallMS: Int64
    let us: UInt64
    let take: UInt64
    let event: TraceName
    let value: UInt32?
    let count: UInt32
    let info: TraceBuild
    let usage: TraceReading?

    func encoded(_ encoder: JSONEncoder) throws -> Data {
        guard schema == 1, info.os.count == 3, info.version.count <= 3,
            info.revision < (1 << 48), session > 0, session < 1 << 53, seq > 0, count > 0,
            (usage?.processes.count ?? 0) <= 9
        else { throw TraceFailure.invalid }
        var bytes = try encoder.encode(self)
        bytes.append(10)
        guard bytes.count <= Self.limit else { throw TraceFailure.tooLarge }
        return bytes
    }
    static let limit = 8192
}
