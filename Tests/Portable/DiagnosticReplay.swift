import Foundation

/// Two projections from a bounded, content-free trace. Replay raw input edges
/// and async callbacks against the independent oracle. Audit real submissions
/// separately so a correct simulation cannot excuse a bad recorded outcome.
struct DiagnosticReplay {
    typealias Event = Diagnostics.Event
    enum Problem: Error, Equatable {
        case malformed, impossibleSubmission, repeatedSubmission, impossibleReadback
    }

    private struct Report: Decodable {
        let schema: Int
        let version: String
        let build: String
        let revision: String?
        let wrapped: Bool?
        let events: [Step]
    }
    private struct Step: Decodable {
        let ms: UInt64
        let event: Event
    }

    private(set) var edges = [Interaction]()
    private(set) var accepted = [Interaction]()
    private(set) var truncated = false
    private(set) var faultCount = 0
    private(set) var submissions = 0
    private(set) var posted = 0
    private(set) var observed = 0
    private(set) var samples = false
    private(set) var verifiedRoute = false

    init(_ data: Data) throws {
        guard data.count <= 32_768,
            let report = try? JSONDecoder().decode(Report.self, from: data),
            let fields = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let entries = fields["events"] as? [[String: Any]],
            entries.count <= 128, entries.count == report.events.count,
            entries.allSatisfy({ Set($0.keys) == ["ms", "event"] }),
            fields.keys.allSatisfy({
                ["version", "build", "revision", "schema", "events", "wrapped"].contains($0)
            }),
            report.schema == 2 || report.schema == 3,
            (report.schema == 3) == (report.wrapped != nil),
            [report.version, report.build].allSatisfy({ value in
                (1...32).contains(value.utf8.count)
                    && value.allSatisfy { $0.isASCII && ($0.isNumber || $0 == ".") }
            })
        else { throw Problem.malformed }
        if let revision = report.revision {
            guard revision.utf8.count == 12, revision.allSatisfy({ $0.isASCII && $0.isHexDigit })
            else { throw Problem.malformed }
        }
        truncated = report.wrapped ?? (entries.count == 128)
        guard !truncated || entries.count == 128 else { throw Problem.malformed }

        var now: UInt64 = 0
        var known = !truncated
        var pending = false
        var claimed = false
        var issued = false
        var awaitingReadback = 0
        var startBy = Interaction.toggle
        var lastPress: UInt64?
        for entry in report.events {
            guard entry.ms >= now else { throw Problem.malformed }
            now = entry.ms
            switch entry.event {
            case .togglePressed:
                edges.append(.toggle)
                startBy = .toggle
            case .pushPressed:
                edges.append(.push)
                startBy = .push
            case .pushReleased: edges.append(.release)
            case .mousePressed:
                edges.append(.pressMouse)
                startBy = .pressMouse
                lastPress = now
            case .mouseReleased:
                if let lastPress, now - lastPress >= 300 { edges.append(.longWait) }
                lastPress = nil
                edges.append(.releaseMouse)
            case .cancelPressed: edges.append(.escape)
            case .start:
                known = true
                pending = false
                issued = false
                claimed = false
                accepted.append(startBy)
                startBy = .toggle
            case .captureLive:
                accepted.append(.ready)
                edges.append(.ready)
            case .routeVerified:
                verifiedRoute = true
                if report.schema == 2 { accepted.append(.ready) }
            case .silent, .receiving: samples = true
            case .permissionDenied, .routeFailed:
                accepted.append(.deny)
                edges.append(.deny)
                faultCount += 1
            case .inputStalled, .disconnected:
                accepted.append(.unplug)
                edges.append(.unplug)
                faultCount += 1
            case .stop:
                pending = true
                accepted.append(.toggle)
            case .modelWait:
                accepted.append(.loading)
                edges.append(.loading)
            case .modelAvailable:
                accepted.append(.loaded)
                edges.append(.loaded)
            case .deliveryClaimed:
                if known && (!pending || claimed) { throw Problem.impossibleSubmission }
                claimed = true
            case .submitted, .historyOnly:
                if known && issued { throw Problem.repeatedSubmission }
                if known && (!pending || !claimed) { throw Problem.impossibleSubmission }
                issued = true
                let action = entry.event == .submitted ? Interaction.reply : .writeFailed
                accepted.append(action)
                edges.append(action)
                if entry.event == .submitted { submissions += 1 }
            case .pastePosted:
                posted += 1
                awaitingReadback += 1
            case .pasteObserved, .pasteUnconfirmed:
                if !truncated && awaitingReadback == 0 { throw Problem.impossibleReadback }
                if awaitingReadback > 0 { awaitingReadback -= 1 }
                if entry.event == .pasteObserved { observed += 1 }
            case .timeout, .engineFailure:
                let action = entry.event == .timeout ? Interaction.timeout : .helperExit
                edges.append(action)
                accepted.append(action)
                faultCount += 1
            case .failure, .cancel, .dismissed, .noSpeech, .closing:
                pending = false
                known = true
                accepted.append(.directCancel)
                if entry.event == .failure { faultCount += 1 }
            default: break
            }
        }
    }

    @MainActor func run() async {
        await Replay.verify(edges + Replay.recover, seed: 0)
        await Replay.verify(accepted + Replay.recover, seed: 0)
        print(
            "PASS diagnostic projections, edges", edges.count, "resolved", accepted.count,
            "truncated", truncated, "fault markers", faultCount,
            "submissions", submissions, "posted", posted, "observed", observed,
            "has route verification", verifiedRoute, "has sample observations", samples)
        // Only the closed, synthetic event codes can leave the process.
        for steps in [edges, accepted] where !steps.isEmpty {
            print(
                "scripts/portable.sh --trace "
                    + (steps + Replay.recover).map { String($0.rawValue) }.joined(separator: ","))
        }
    }

    @MainActor static func check() async throws {
        let signals = Diagnostics()
        signals.record(.start)
        for i in 0..<40_000 { signals.record(i.isMultiple(of: 2) ? .silent : .receiving) }
        signals.record(.stop)
        let compact = try signals.export()
        let compactFields = try JSONSerialization.jsonObject(with: compact) as! [String: Any]
        let retained = compactFields["events"] as! [[String: Any]]
        precondition(
            retained.count == 5 && retained[0]["event"] as? String == "start"
                && retained[3]["event"] as? String == "receiving",
            "signal storm evicted recent history")

        let valid: [Event] = [
            .pushPressed, .start, .followingDefault, .routeVerified, .captureLive,
            .waiting, .silent, .receiving, .pushReleased, .stop, .draining, .modelWait,
            .modelAvailable,
            .modelDeferred, .inference, .reply, .deliveryClaimed, .submitted, .pastePosted,
            .pasteObserved,
            .clipboardRestored, .historySaved, .dismissed, .togglePressed, .start,
            .permissionDenied, .failure, .cancelPressed, .cancel,
        ]
        func data(_ events: [Event]) throws -> Data {
            let log = Diagnostics()
            for event in events { log.record(event) }
            return try log.export()
        }
        let positive = try DiagnosticReplay(data(valid))
        precondition(positive.observed == 1 && positive.posted == 1 && positive.submissions == 1)
        await Replay.verify(positive.edges + Replay.recover, seed: 0)
        await Replay.verify(positive.accepted + Replay.recover, seed: 0)
        let start: [Event] = [.start, .captureLive, .stop, .deliveryClaimed]
        for (events, expected) in [
            (start + [.cancel, .submitted], Problem.impossibleSubmission),
            (start + [.submitted, .submitted], .repeatedSubmission),
            (start + [.pasteObserved], .impossibleReadback),
        ] {
            do {
                _ = try DiagnosticReplay(data(events))
                preconditionFailure("invalid recorded effect accepted")
            } catch let error as Problem { precondition(error == expected) }
        }
        var fields = compactFields
        fields["extra"] = "blocked"
        let malformed = try JSONSerialization.data(withJSONObject: fields)
        for bad in [Data(), Data(repeating: 0, count: 32_769), malformed] {
            do {
                _ = try DiagnosticReplay(bad)
                preconditionFailure("unsupported trace accepted")
            } catch let error as Problem { precondition(error == .malformed) }
        }
        let wrapped = try DiagnosticReplay(data([Event](repeating: .start, count: 150)))
        precondition(wrapped.truncated)
        print(
            "PASS private trace projection, overflow, storms, schema, late, repeated and false receipts"
        )
    }
}
