import Foundation
import LightTTSRuntime

private final class Response<T>: @unchecked Sendable {
    private let ready = DispatchSemaphore(value: 0)
    private var result: T?
    func receive(_ value: T) {
        result = value
        ready.signal()
    }
    func wait() -> T {
        precondition(ready.wait(timeout: .now() + .seconds(10)) == .success)
        return result!
    }
}

@main enum TraceCheck {
    static var fm: FileManager { .default }
    static func expectFailure(_ operation: () throws -> Void) {
        do {
            try operation()
            preconditionFailure("a denied file operation succeeded")
        } catch {}
    }
    static func inspect(_ journal: TraceJournal) -> TraceJournal.Status {
        let reply = Response<TraceJournal.Status>()
        journal.inspect { reply.receive($0) }
        return reply.wait()
    }
    static func read(_ journal: TraceJournal, _ to: URL, invalid: Int = 0) throws -> [TraceRecord] {
        let reply = Response<Result<TraceArchive.Export, Error>>()
        journal.export(to: to) { reply.receive($0) }
        let count = try reply.wait().get()
        precondition(count.invalid == invalid)
        let raw = try Data(contentsOf: to)
        let rows = try raw.split(separator: 10).map {
            try JSONDecoder().decode(TraceRecord.self, from: $0)
        }
        precondition(count.records == rows.count)
        return rows
    }

    static func privacy(_ tmp: URL) throws {
        let log = Diagnostics()
        let root = tmp.appendingPathComponent("private")
        let journal = TraceJournal(archive: TraceArchive(root: root)) { ([], 0) }
        for _ in 0..<1000 { log.record(.start) }
        precondition(!fm.fileExists(atPath: root.path) && !log.tracing)
        journal.start()
        log.attach(journal)
        log.trace(.launch)
        let privateID = "/Users/private/Audio/device-702 secret-name-33"
        log.record(.start)
        let first = log.context()
        log.identify(.requestedRoute, .init(privateID))
        log.identify(.actualRoute, .init(privateID))
        log.identify(.modelChoice, .init("private-model-token"))
        log.record(.routeVerified)
        for i in 0..<10000 { log.record(i.isMultiple(of: 2) ? .silent : .receiving) }
        // A panel change and a delayed route callback are not sample updates.
        log.trace(.popupRepositioned)
        log.trace(.routeNotice, attempt: Diagnostics.outsideTake)
        log.trace(.routeNotice, attempt: first)
        log.record(.stop)
        log.record(.pastePosted, attempt: first)
        log.trace(.phaseIdle)
        log.trace(.wake)
        log.record(.start)
        log.record(.pasteObserved, attempt: first)
        log.record(.cancel)
        log.trace(.traceStopped)
        log.attach(nil)
        precondition(journal.stop(wait: true))
        log.record(.start)
        let path = root.appendingPathComponent("local-0.jsonl")
        let attrs = try fm.attributesOfItem(atPath: path.path)
        precondition(attrs[.posixPermissions] as? Int == 0o600)
        let dirAttrs = try fm.attributesOfItem(atPath: root.path)
        precondition(dirAttrs[.posixPermissions] as? Int == 0o700)
        // Inject arbitrary extra fields and a malformed line into a real
        // segment. A blind file copy would leak them.
        let file = try FileHandle(forWritingTo: path)
        let raw = try Data(contentsOf: path)
        let firstLine = raw.prefix(while: { $0 != 10 })
        var object = try JSONSerialization.jsonObject(with: firstLine) as! [String: Any]
        object["windowTitle"] = "private-clipboard-921"
        try file.seekToEnd()
        try file.write(contentsOf: JSONSerialization.data(withJSONObject: object))
        try file.write(contentsOf: Data("\nprivate-secret-523\n".utf8))
        try file.close()
        let output = tmp.appendingPathComponent("audit.jsonl")
        let rows = try read(journal, output, invalid: 1)
        let text = try String(contentsOf: output, encoding: .utf8)
        precondition(!text.contains("private") && !text.contains("windowTitle"))
        precondition(rows.count < 32)
        let starts = rows.filter { $0.event == .event(.start) }
        precondition(starts.count == 2 && starts[0].take != starts[1].take)
        precondition(rows.first { $0.event == .event(.pasteObserved) }?.take == starts[0].take)
        precondition(rows.first { $0.event == .step(.wake) }?.take == 0)
        let aliases = rows.filter {
            [.step(.requestedRoute), .step(.actualRoute), .step(.modelChoice)].contains($0.event)
        }.compactMap(\.value)
        precondition(aliases == [1, 1, 2])
        let signals = rows.filter { [.event(.silent), .event(.receiving)].contains($0.event) }
        precondition(rows.filter { $0.event == .step(.popupRepositioned) }.map(\.count) == [1])
        let notices = rows.filter { $0.event == .step(.routeNotice) }
        precondition(notices.map(\.take) == [0, starts[0].take] && notices.map(\.count) == [1, 1])
        precondition(signals.last?.event == .event(.receiving))
        precondition(signals.reduce(0) { $0 + Int($1.count) } == 10000)
        expectFailure { _ = try read(journal, output) }
        let erased = Response<Bool>()
        journal.erase { erased.receive($0) }
        precondition(erased.wait() && !fm.fileExists(atPath: path.path))
        precondition(fm.fileExists(atPath: output.path))
        print("PASS private export, closed fields, scoped aliases, late readback, stop and erase")
    }

    static func retention(_ tmp: URL) throws {
        let root = tmp.appendingPathComponent("rotating")
        let segment = 1024
        let slots = 4
        let log = Diagnostics()
        func launch() -> TraceJournal {
            let archive = TraceArchive(root: root, maximum: segment, slots: slots)
            let journal = TraceJournal(archive: archive) { ([], 0) }
            journal.start()
            log.attach(journal)
            log.trace(.launch)
            return journal
        }
        let writer = launch()
        for _ in 0..<100 {
            log.record(.start)
            log.record(.cancel)
        }
        log.attach(nil)
        precondition(writer.stop(wait: true))
        let files = try fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
        precondition(files.count == slots && inspect(writer).written == 201)
        for file in files {
            let data = try Data(contentsOf: file)
            precondition(data.count <= segment)
        }
        let path = root.appendingPathComponent("local-0.jsonl")
        let stream = try FileHandle(forWritingTo: path)
        try stream.seekToEnd()
        try stream.write(contentsOf: Data("{\"seq\":".utf8))
        try stream.close()
        let resumed = launch()
        log.trace(.shutdown)
        log.attach(nil)
        precondition(resumed.stop(wait: true))
        let rows = try read(resumed, tmp.appendingPathComponent("recovered.jsonl"))
        precondition(rows[0].seq > 1 && rows.last?.event == .step(.shutdown))
        precondition(rows.contains { $0.event == .step(.recoveredTail) })
        precondition(rows.contains { $0.event == .step(.previousExitUnknown) })
        let next = launch()
        precondition(inspect(next).written == 1)
        precondition(next.stop(wait: true))
        print("PASS bounded rotation, retained suffix, torn write and unclean exit detection")
    }

    static func failures(_ tmp: URL) throws {
        let missing = tmp.appendingPathComponent("missing")
        let root = missing.appendingPathComponent("deferred")
        let log = Diagnostics()
        let journal = TraceJournal(archive: TraceArchive(root: root)) { ([], 0) }
        journal.start()
        log.attach(journal)
        log.trace(.launch)
        precondition(inspect(journal).failed > 0)
        try fm.createDirectory(at: missing, withIntermediateDirectories: false)
        log.record(.start)
        let rows = try read(journal, tmp.appendingPathComponent("after-retry.jsonl"))
        precondition(rows.first?.event == .step(.writeFailed) && rows.last?.event == .event(.start))
        log.attach(nil)
        precondition(journal.stop(wait: true))
        let outsider = tmp.appendingPathComponent("unrelated")
        let bytes = Data("never disclose this file".utf8)
        try bytes.write(to: outsider)
        let path = root.appendingPathComponent("local-0.jsonl")
        try fm.removeItem(at: path)
        try fm.createSymbolicLink(at: path, withDestinationURL: outsider)
        expectFailure { _ = try TraceArchive(root: root).recover() }
        expectFailure { _ = try read(journal, tmp.appendingPathComponent("bad-link")) }
        try fm.removeItem(at: path)
        try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: outsider.path)
        try fm.linkItem(at: outsider, to: path)
        expectFailure { _ = try TraceArchive(root: root).recover() }
        try TraceArchive(root: root).erase()
        let unchanged = try Data(contentsOf: outsider)
        precondition(unchanged == bytes)
        let indirect = tmp.appendingPathComponent("redirect")
        try fm.createSymbolicLink(at: indirect, withDestinationURL: root)
        expectFailure { _ = try TraceArchive(root: indirect).recover() }
        print("PASS storage failure, retry, no directory or segment symlinks and no hard links")
    }

    static func blocked(_ tmp: URL) throws {
        let root = tmp.appendingPathComponent("blocked")
        let entered = DispatchSemaphore(value: 0)
        let release = DispatchSemaphore(value: 0)
        let journal = TraceJournal(archive: TraceArchive(root: root), capacity: 16) {
            entered.signal()
            precondition(release.wait(timeout: .now() + .seconds(10)) == .success)
            return ([], 0)
        }
        let log = Diagnostics()
        journal.start()
        log.attach(journal)
        log.trace(.launch)
        precondition(entered.wait(timeout: .now() + .seconds(5)) == .success)
        DispatchQueue.concurrentPerform(iterations: 10000) { _ in log.trace(.phaseRecording) }
        release.signal()
        let status = inspect(journal)
        precondition(status.dropped == 9984 && status.written == 18)
        precondition(journal.stop(wait: true))
        let rows = try read(journal, tmp.appendingPathComponent("overload.jsonl"))
        precondition(rows.last?.event == .step(.lostEvents) && rows.last?.value == 9984)
        print("PASS bounded admission during blocked I/O and exact drop accounting")
    }

    static func main() throws {
        let tmp = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: tmp, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: tmp) }
        try privacy(tmp)
        try retention(tmp)
        try failures(tmp)
        try blocked(tmp)
    }
}
