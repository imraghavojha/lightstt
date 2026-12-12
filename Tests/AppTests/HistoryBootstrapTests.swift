import Foundation
import LightTTSCore
import LightTTSRuntime
import XCTest

@testable import LightTTS

@MainActor
final class HistoryBootstrapTests: XCTestCase {
    private let fm = FileManager.default

    func testSaveDeleteAndEarlyQuitBeforeInitialReadIsInstalled() async throws {
        let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: folder) }
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent("history.json")
        let early = HistoryEntry(text: "early", date: Date())
        let prior = HistoryEntry(text: "original", date: Date())
        let removed = HistoryEntry(text: "delete", date: Date())
        let audio: [Float] = [0.1, 0.6, -0.2, 0]
        for quit in [false, true] {
            try JSONEncoder().encode([prior]).write(to: file)
            let models = ModelSession(library: ModelLibrary(), onFailure: { _ in XCTFail() })
            defer { models.shutdown() }
            let library = HistoryLibrary(
                models: models, recording: { false }, report: { _ in XCTFail() },
                changed: {}, fixedFolder: folder)
            library.beginLoading()
            library.commit(early, samples: audio)
            library.commit(removed, samples: audio)
            library.delete(removed.id)
            if quit { library.close() }
            await library.flush()
            let disk = try JSONDecoder().decode([HistoryEntry].self, from: Data(contentsOf: file))
            XCTAssertEqual(disk.map(\.id), [early.id, prior.id])
            XCTAssertNotNil(disk.first?.waveform)
            XCTAssertEqual(try AudioFileReader.read(XCTUnwrap(library.audioURL(disk[0]))), audio)
            await library.finishLoading()
            if !quit {
                XCTAssertEqual(library.entries, disk)
                library.delete(prior.id)
                await library.flush()
                let updated = try JSONDecoder().decode(
                    [HistoryEntry].self, from: Data(contentsOf: file))
                XCTAssertEqual(updated.map(\.id), [early.id])
            }
        }
    }

    func testDamagedIndexIsPreservedExactlyOnceBeforeAnyWrite() async throws {
        let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: folder) }
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent("history.json")
        let original = Data("[{\"te".utf8)
        try original.write(to: file)
        let models = ModelSession(library: ModelLibrary(), onFailure: { _ in XCTFail() })
        defer { models.shutdown() }
        let library = HistoryLibrary(
            models: models, recording: { false }, report: { _ in XCTFail() },
            changed: {}, fixedFolder: folder)
        library.beginLoading()
        await library.finishLoading()
        XCTAssertNotNil(library.warning)
        XCTAssertEqual(try Data(contentsOf: file), original)
        let entry = HistoryEntry(text: "new", date: Date())
        library.commit(entry, samples: nil)
        library.save()
        await library.flush()
        XCTAssertFalse(library.needsRetry)
        let backups = try fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("history-unreadable-") }
        XCTAssertEqual(backups.count, 1)
        XCTAssertEqual(try Data(contentsOf: XCTUnwrap(backups.first)), original)
        let index = try JSONDecoder().decode([HistoryEntry].self, from: Data(contentsOf: file))
        XCTAssertEqual(index.map(\.id), [entry.id])
    }
}
