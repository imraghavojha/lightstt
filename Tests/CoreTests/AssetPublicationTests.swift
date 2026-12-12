import Foundation
import XCTest

@testable import LightTTSCore

final class AssetPublicationTests: XCTestCase {
    func testRejectionAndCancellationPreservePreviousInstall() async throws {
        let fm = FileManager.default
        let temp = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: temp) }
        let stage = temp.appendingPathComponent("stage")
        let live = temp.appendingPathComponent("live")
        try fm.createDirectory(at: live, withIntermediateDirectories: true)
        try fm.createDirectory(at: stage, withIntermediateDirectories: true)
        let file = "component"
        let old = live.appendingPathComponent(file)
        let next = stage.appendingPathComponent(file)
        var model = Model(id: "test", name: "test", engine: "sherpa")
        model.files = [ModelFile(path: file, url: next, size: 3, sha256: "")]
        let prior = Data([1, 2, 3])
        let new = Data([4, 5, 6])
        try prior.write(to: old)
        for bytes in [Data(), new.prefix(2), Data([1, 2, 3, 4])] {
            try bytes.write(to: next)
            XCTAssertThrowsError(try ModelStore.publish(model, from: stage, to: live))
            XCTAssertEqual(try Data(contentsOf: old), prior)
        }
        try new.write(to: next)
        let transfer = Task { [model] in
            withUnsafeCurrentTask { $0?.cancel() }
            try ModelStore.publish(model, from: stage, to: live)
        }
        do {
            try await transfer.value
            XCTFail("canceled transfer published")
        } catch is CancellationError {}
        XCTAssertEqual(try Data(contentsOf: old), prior)
        try ModelStore.publish(model, from: stage, to: live)
        XCTAssertEqual(try Data(contentsOf: old), new)
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: temp.path), ["live"])
        XCTAssertTrue(ModelStore.complete(model, at: live))
        let single = Model(id: "file", name: "file", engine: "whisper", size: 3)
        XCTAssertTrue(ModelStore.complete(single, at: old))
        try new.prefix(2).write(to: old)
        XCTAssertFalse(ModelStore.complete(single, at: old))
        XCTAssertFalse(ModelStore.complete(model, at: live))
    }

    func testCatalogLayoutAndStagingNamespace() throws {
        let entries = try ModelCatalog.load()
        let valid = Set(["v2", "v3", "ultra", "redux", "tdt-ctc-110m", "ja"])
        for model in entries where ["parakeet", "canary"].contains(model.engine) {
            if model.engine == "parakeet" {
                XCTAssertTrue(valid.contains(try XCTUnwrap(model.version)))
            }
            let stage = UUID()
            let url = ModelStore.path(model, staging: stage)
            XCTAssertEqual(url.lastPathComponent, ModelStore.path(model).lastPathComponent)
            XCTAssertEqual(
                url.deletingLastPathComponent().lastPathComponent, ".stage-" + stage.uuidString)
            XCTAssertNotEqual(url, ModelStore.path(model))
            XCTAssertNotEqual(url, ModelStore.path(model, staging: UUID()))
        }
    }
}
