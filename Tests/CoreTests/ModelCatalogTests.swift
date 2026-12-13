import XCTest
@testable import LightTTSCore

final class ModelCatalogTests: XCTestCase {
    func testDefaultModelIsAvailableInCatalog() throws {
        let model = try XCTUnwrap(
            ModelCatalog.load().first { $0.id == ModelDefaults.selectedModel }
        )
        XCTAssertEqual(model.engine, "parakeet")
    }

    func testCohereModelDownloadsPinnedVerifiedFiles() throws {
        let model = try XCTUnwrap(ModelCatalog.load().first { $0.engine == "cohere" })
        let files = try XCTUnwrap(model.files)
        XCTAssertEqual(model.size, files.reduce(0) { $0 + $1.size })
        for name in ["cohere_encoder_v3.mlmodelc", "cohere_decoder_cache_external_v4.mlmodelc"] {
            XCTAssertTrue(files.contains { $0.path == "\(name)/weights/weight.bin" })
        }
        XCTAssertTrue(files.contains { $0.path == "vocab.json" })
        for file in files {
            XCTAssertEqual(file.url.scheme, "https")
            XCTAssertFalse(file.url.path.contains("/resolve/main/"))
            XCTAssertEqual(file.sha256.count, 64)
        }
    }

    func testCatalogHasUniqueSafeIDs() throws {
        let models = try ModelCatalog.load()
        XCTAssertFalse(models.isEmpty)
        XCTAssertEqual(Set(models.map(\.id)).count, models.count)
        for model in models {
            XCTAssertFalse(model.id.isEmpty)
            XCTAssertFalse(model.id.contains("/"))
            XCTAssertNotEqual(model.id, ".")
            XCTAssertNotEqual(model.id, "..")
        }
    }
}
