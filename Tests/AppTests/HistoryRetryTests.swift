import Foundation
import LightTTSCore
import LightTTSRuntime
import XCTest

@testable import LightTTS

@MainActor
final class HistoryRetryTests: XCTestCase {
    func testFullFailedQueueDoesNotGrowOrResurrectADeletedRecording() async throws {
        let fm = FileManager.default
        let base = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: base, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: base) }
        let blocked = base.appendingPathComponent("Recordings")
        try Data([3]).write(to: blocked)
        let models = ModelSession(library: ModelLibrary(), onFailure: { _ in XCTFail() })
        defer { models.shutdown() }
        let library = HistoryLibrary(
            models: models, recording: { false }, report: { _ in XCTFail() },
            changed: {}, fixedFolder: base)
        library.install([])
        let audio: [Float] = [0, 0.25, 0.5, -0.5, 0]
        for i in 0..<8 {
            XCTAssertTrue(library.canAcceptRecording)
            library.commit(HistoryEntry(text: String(i), date: Date()), samples: audio)
            await library.flush()
            XCTAssertTrue(library.needsRetry)
        }
        XCTAssertFalse(library.canAcceptRecording)
        XCTAssertNotNil(library.warning)
        let deleted = try XCTUnwrap(library.entries.first)
        library.delete(deleted.id)
        await library.flush()
        XCTAssertTrue(library.canAcceptRecording)
        library.commit(HistoryEntry(text: "new", date: Date()), samples: audio)
        await library.flush()
        XCTAssertFalse(library.canAcceptRecording)
        try fm.moveItem(at: blocked, to: base.appendingPathComponent("previous"))
        library.retry()
        library.retry()
        await library.flush()
        XCTAssertFalse(library.needsRetry)
        XCTAssertNil(library.warning)
        XCTAssertTrue(library.canAcceptRecording)
        let data = try Data(contentsOf: library.url)
        let saved = try JSONDecoder().decode([HistoryEntry].self, from: data)
        XCTAssertEqual(saved.map(\.id), library.entries.map(\.id))
        XCTAssertEqual(saved.count, 8)
        XCTAssertFalse(saved.contains { $0.id == deleted.id })
        let wavs = try fm.contentsOfDirectory(atPath: blocked.path)
        XCTAssertEqual(Set(wavs), Set(saved.compactMap(\.audioFile)))
        for entry in saved {
            let file = try XCTUnwrap(library.audioURL(entry))
            XCTAssertEqual(try AudioFileReader.read(file), audio)
        }

        try fm.moveItem(at: blocked, to: base.appendingPathComponent("saved"))
        try Data([4]).write(to: blocked)
        let last = HistoryEntry(text: "shutdown", date: Date())
        library.commit(last, samples: audio)
        await library.flush()
        XCTAssertTrue(library.needsRetry)
        try fm.moveItem(at: blocked, to: base.appendingPathComponent("other"))
        try fm.moveItem(at: base.appendingPathComponent("saved"), to: blocked)
        library.close()
        await library.flush()
        XCTAssertFalse(library.needsRetry)
        let finalIndex = try JSONDecoder().decode(
            [HistoryEntry].self, from: Data(contentsOf: library.url))
        XCTAssertEqual(finalIndex.filter { $0.id == last.id }.count, 1)
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: blocked.path).count, 9)
    }
}

extension HistoryRetryTests {
    func testEarlyQuitRetriesPreserveRowsEvenWhenLoadingFinishedAfterClose() async throws {
        let fm = FileManager.default
        let base = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: base, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: base) }
        let blocked = base.appendingPathComponent("Recordings")
        try Data([3]).write(to: blocked)
        let models = ModelSession(library: ModelLibrary(), onFailure: { _ in XCTFail() })
        defer { models.shutdown() }
        let library = HistoryLibrary(
            models: models, recording: { false }, report: { _ in XCTFail() },
            changed: {}, fixedFolder: base)
        let earlier = HistoryEntry(text: "old", date: Date())
        let take = HistoryEntry(text: "current", date: Date())
        let samples: [Float] = [0.125, 0.25, -0.25]
        try JSONEncoder().encode([earlier]).write(to: library.url)
        library.beginLoading()
        library.commit(take, samples: samples)
        library.close()
        await library.finishLoading()
        await library.flush()
        XCTAssertTrue(library.needsRetry)
        let mayStay = await library.mayQuit { .stay }
        XCTAssertFalse(mayStay)
        let explicitLoss = await library.mayQuit { .discard }
        XCTAssertTrue(explicitLoss)
        XCTAssertTrue(library.needsRetry)
        try fm.moveItem(at: blocked, to: base.appendingPathComponent("previous"))
        await library.flush()
        XCTAssertFalse(library.needsRetry)
        let saved = try JSONDecoder().decode(
            [HistoryEntry].self, from: Data(contentsOf: library.url))
        XCTAssertEqual(saved.map(\.id), [take.id, earlier.id])
        XCTAssertEqual(try AudioFileReader.read(XCTUnwrap(library.audioURL(saved[0]))), samples)
    }
}

extension HistoryRetryTests {
    func testNoLastChanceWriteAfterExplicitDiscardOnReconnection() async throws {
        let fm = FileManager.default
        let base = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: base, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: base) }
        let blocked = base.appendingPathComponent("Recordings")
        try Data([3]).write(to: blocked)
        let models = ModelSession(library: ModelLibrary(), onFailure: { _ in XCTFail() })
        defer { models.shutdown() }
        let library = HistoryLibrary(
            models: models, recording: { false }, report: { _ in XCTFail() },
            changed: {}, fixedFolder: base)
        library.install([])
        library.commit(HistoryEntry(text: "unsaved", date: Date()), samples: [0, -0.125, 0.25])
        var prompted = 0
        let approved = await library.mayQuit {
            prompted += 1
            XCTAssertTrue(library.needsRetry)
            do {
                try fm.moveItem(at: blocked, to: base.appendingPathComponent("previous"))
            } catch {
                XCTFail("Could not restore storage")
            }
            return .discard
        }
        XCTAssertTrue(approved)
        XCTAssertEqual(prompted, 1)
        library.close()
        await library.finishApprovedQuit()
        XCTAssertTrue(library.needsRetry)
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: base.path), ["previous"])
    }
}

extension HistoryRetryTests {
    func testMissingDamagedFileNoLongerBlocksSaves() throws {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: folder) }
        let file = folder.appendingPathComponent("history.json")
        let index = HistoryIndex()
        index.preserveBeforeWriting(file)
        let entry = HistoryEntry(text: "new", date: Date())
        try index.save([entry], to: file)
        XCTAssertEqual(
            try JSONDecoder().decode([HistoryEntry].self, from: Data(contentsOf: file)), [entry])
    }

    func testChangeFolderRetriesUnsavedAudioAndMetadata() async throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: root) }
        let source = root.appendingPathComponent("old", isDirectory: true)
        let destination = root.appendingPathComponent("new", isDirectory: true)
        try fm.createDirectory(at: destination, withIntermediateDirectories: true)
        try Data().write(to: source.deletingLastPathComponent().appendingPathComponent("old"))
        let models = ModelSession(library: ModelLibrary(), onFailure: { _ in XCTFail() })
        defer { models.shutdown() }
        let library = HistoryLibrary(
            models: models, recording: { false }, report: { XCTFail($0) },
            changed: {}, fixedFolder: source)
        library.install([])
        let audio: [Float] = [0, 0.125, -0.25]
        let entry = HistoryEntry(text: "unsaved", date: Date())
        library.commit(entry, samples: audio)
        await library.flush()
        XCTAssertTrue(library.needsRetry)
        try fm.removeItem(at: source)
        try fm.createDirectory(at: source, withIntermediateDirectories: true)
        try library.changeFolder(destination)
        await library.flush()
        XCTAssertFalse(library.needsRetry)
        XCTAssertEqual(
            library.url.deletingLastPathComponent().path, destination.resolvingSymlinksInPath().path
        )
        let saved = try JSONDecoder().decode(
            [HistoryEntry].self, from: Data(contentsOf: library.url))
        XCTAssertEqual(saved.map(\.id), [entry.id])
        XCTAssertEqual(try AudioFileReader.read(XCTUnwrap(library.audioURL(saved[0]))), audio)
    }
}
