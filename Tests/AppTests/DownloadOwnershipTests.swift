import Foundation
import LightTTSCore
import LightTTSRuntime
import XCTest

@testable import LightTTS

@MainActor final class DownloadOwnershipTests: XCTestCase {
    private var callbacks: [@Sendable (Double) -> Void] = []
    private var blocked: CheckedContinuation<Void, Never>?

    private func hold(_ model: Model, _ progress: @escaping @Sendable (Double) -> Void) async throws
    {
        callbacks.append(progress)
        await withCheckedContinuation { blocked = $0 }
        try Task.checkCancellation()
    }

    private func waitUntil(_ predicate: () -> Bool) async throws {
        let end = ProcessInfo.processInfo.systemUptime + 2
        while !predicate() {
            guard ProcessInfo.processInfo.systemUptime < end else {
                throw CancellationError()
            }
            try await Task.sleep(nanoseconds: 1_000_000)
        }
    }

    func testCanceledTransferCannotUpdateRetryForSameModel() async throws {
        let library = ModelLibrary()
        let model = Model(id: "repeated", name: "repeated", engine: "whisper")
        defer { blocked?.resume() }
        for i in 0..<20 {
            library.download(model, using: hold)
            library.download(model, using: hold)
            try await waitUntil { self.blocked != nil }
            XCTAssertEqual(callbacks.count, i + 1)
            XCTAssertEqual(library.modelProgress.value, 0)
            for callback in callbacks.dropLast() { callback(1) }
            callbacks[i](.nan)
            callbacks[i](0.25)
            try await waitUntil { library.modelProgress.value == 0.25 }
            library.cancelDownload()
            callbacks[i](0.9)
            blocked?.resume()
            blocked = nil
            await library.finishDownload()
            XCTAssertNil(library.busyModel)
            XCTAssertEqual(library.modelProgress.value, 0.25)
        }
    }

    func testCaptureAndHistoryProtectTheirModelAndFallbackFromDeletion() async throws {
        let library = ModelLibrary()
        let id =
            ProcessInfo.processInfo.environment["LIGHTTTS_TEST_MODEL"]
            ?? UserDefaults.standard.string(forKey: "selectedModel") ?? ModelDefaults.selectedModel
        var model = Model(id: id, name: "fake", engine: "cloud")
        model.fallbackID = "local-fallback"
        library.installCatalog([model])
        let session = ModelSession(library: library, onFailure: { _ in XCTFail() })
        defer { session.shutdown() }
        for phase in [RecordingPhase.starting, .recording, .processing(.transcribing)] {
            session.update(phase: phase)
            if case .processing = phase { XCTAssertNotNil(session.claimAtStop()) }
            XCTAssertEqual(library.canDelete?(id), false)
            XCTAssertEqual(library.canDelete?("local-fallback"), false)
            XCTAssertEqual(library.canDelete?("unrelated"), true)
        }
        session.update(phase: .idle)
        XCTAssertEqual(library.canDelete?(id), true)
        session.historyRequest = session.selected()
        XCTAssertEqual(library.canDelete?("local-fallback"), false)
        session.historyRequest = nil
        XCTAssertEqual(library.canDelete?("local-fallback"), true)
    }
}
