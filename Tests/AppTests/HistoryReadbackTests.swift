import Foundation
import LightTTSCore
import LightTTSRuntime
import XCTest

final class HistoryReadbackTests: XCTestCase {
    func testIncompleteHistoryIsNeverReprocessedAsAShorterRecording() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let body = RecordingWAV.encode([0, 0.5, 0.25, -0.125])
        try body.dropLast(4).write(to: url)
        XCTAssertThrowsError(try AudioFileReader.read(url))
    }

    func testLibraryReaderReturnsEverySampleWithoutPaddingOrConversion() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        for length in [1, 1_024, 16_383, 16_384, 16_385, 46_749, 320_037] {
            var samples = (0..<length).map { Float(($0 % 511) - 255) / 512 }
            samples[0] = -0.5
            samples[length - 1] = 0.75
            try RecordingWAV.encode(samples).write(to: url)
            let decoded = try AudioFileReader.read(url)
            XCTAssertEqual(decoded.count, length)
            XCTAssertTrue(samples.elementsEqual(decoded, by: { $0.bitPattern == $1.bitPattern }))
        }
    }
}
