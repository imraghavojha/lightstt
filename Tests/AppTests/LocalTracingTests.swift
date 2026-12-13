import AppKit
import Foundation
import LightTTSRuntime
import XCTest

@testable import LightTTS

@MainActor
final class LocalTracingTests: XCTestCase {
    private func ready(_ owner: LocalTracing) async throws {
        for _ in 0..<500 {
            if !owner.busy { return }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        XCTFail("Trace operation stalled")
    }

    private func records(_ file: URL) throws -> [TraceRecord] {
        try Data(contentsOf: file).split(separator: 10).map {
            try JSONDecoder().decode(TraceRecord.self, from: $0)
        }
    }

    func testBuildPolicyAndLocalControlsAcrossStopsExportsAndErase() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory.appendingPathComponent(suite)
        let root = tmp.appendingPathComponent("journal")
        try fm.createDirectory(at: tmp, withIntermediateDirectories: false)
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? fm.removeItem(at: tmp)
        }
        let log = Diagnostics()
        func owner(_ on: Bool) -> LocalTracing {
            LocalTracing(root: root, defaults: defaults, canRecord: on, logger: log)
        }
        let standard = owner(false)
        standard.start(launching: true)
        standard.start()
        XCTAssertFalse(standard.enabled || log.tracing || fm.fileExists(atPath: root.path))
        let trace = owner(true)
        defaults.set("PRIVATE-CANARY-DEVICE", forKey: "inputDeviceUID")
        defaults.set("PRIVATE-CANARY-MODEL", forKey: "selectedModel")
        defaults.set("PRIVATE-CANARY-SECRET", forKey: "unknown")
        defaults.set(false, forKey: "normalizeAudio")
        trace.start(launching: true)
        XCTAssertTrue(trace.enabled && log.tracing)
        trace.start()
        defaults.set(true, forKey: "normalizeAudio")
        NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: defaults)
        log.record(.start)
        log.record(.cancel)
        log.trace(.phaseIdle)
        trace.stop()
        XCTAssertFalse(trace.enabled || log.tracing)
        XCTAssertTrue(defaults.bool(forKey: LocalTracing.stopped))
        log.record(.pasteObserved)
        let next = owner(true)
        next.start(launching: true)
        XCTAssertFalse(next.enabled || log.tracing)
        let export = tmp.appendingPathComponent("copy.jsonl")
        trace.export(to: export)
        try await ready(trace)
        let text = try String(contentsOf: export, encoding: .utf8)
        XCTAssertFalse(text.contains("PRIVATE-CANARY"))
        let rows = try records(export)
        XCTAssertEqual(rows.first?.event, .step(.launch))
        XCTAssertEqual(rows.last?.event, .step(.traceStopped))
        XCTAssertEqual(rows.filter { $0.event == .step(.launch) }.count, 1)
        XCTAssertEqual(rows.filter { $0.event == .step(.recordingOptions) }.map(\.value), [16, 18])
        XCTAssertEqual(rows.filter { $0.event == .step(.inputChoice) }.count, 1)
        XCTAssertFalse(rows.contains { $0.event == .event(.pasteObserved) })
        XCTAssertTrue(rows.contains { $0.event == .event(.cancel) && $0.take == 1 })
        XCTAssertTrue(rows.contains { $0.usage?.processes.first?.worker == 0 })
        // Existing files, including previous exports, must never be replaced.
        standard.export(to: export)
        try await ready(standard)
        XCTAssertTrue(standard.status.hasPrefix("Could not export"))
        XCTAssertEqual(try String(contentsOf: export, encoding: .utf8), text)
        let second = tmp.appendingPathComponent("second.jsonl")
        standard.export(to: second)
        try await ready(standard)
        XCTAssertEqual(try records(second).map(\.event), rows.map(\.event))

        trace.start()
        XCTAssertTrue(trace.enabled && log.tracing)
        XCTAssertFalse(defaults.bool(forKey: LocalTracing.stopped))
        trace.erase()
        try await ready(trace)
        XCTAssertFalse(trace.enabled || log.tracing)
        XCTAssertTrue(defaults.bool(forKey: LocalTracing.stopped))
        XCTAssertTrue(try fm.contentsOfDirectory(atPath: root.path).isEmpty)
        XCTAssertEqual(try String(contentsOf: export, encoding: .utf8), text)
        trace.start()
        trace.stop(shutdown: true)
        let final = tmp.appendingPathComponent("final.jsonl")
        trace.export(to: final)
        try await ready(trace)
        let fresh = try records(final)
        XCTAssertEqual(fresh.first?.seq, 1)
        XCTAssertEqual(fresh.first?.event, .step(.traceEnabled))
        XCTAssertNotEqual(fresh.first?.session, rows.first?.session)
        XCTAssertEqual(fresh.last?.event, .step(.shutdown))
        XCTAssertFalse(defaults.bool(forKey: LocalTracing.stopped))
    }
}
