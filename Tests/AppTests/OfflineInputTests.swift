import AVFoundation
import XCTest

@testable import LightTTS

/// The AVAudioInputNode pulls from memory exclusively. No HAL device, permission
/// prompt, audible output, or assumption about the host's attached microphones.
final class OfflineInputTests: XCTestCase {
    private func render(rate: Double, amplitude: Float) throws -> [Float] {
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1))
        let engine = AVAudioEngine()
        let frames: AVAudioFrameCount = 512
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: frames)
        XCTAssertTrue(engine.isInManualRenderingMode)
        let source = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        let rendered = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        source.frameLength = frames
        let samples = try XCTUnwrap(source.floatChannelData?[0])
        samples.update(repeating: amplitude, count: Int(frames))
        let node = engine.inputNode
        let installed = node.setManualRenderingInputPCMFormat(format) { count in
            guard count <= source.frameCapacity else { return nil }
            source.frameLength = count
            return source.audioBufferList
        }
        guard installed else {
            XCTFail("Manual input setup failed")
            return []
        }
        engine.connect(node, to: engine.mainMixerNode, format: format)
        let converter = try XCTUnwrap(MicrophoneStream(format))
        try engine.start()
        defer { engine.stop() }
        var converted: [Float] = []
        var remaining = AVAudioFrameCount(rate)
        while remaining > 0 {
            let size = min(frames, remaining)
            guard try engine.renderOffline(size, to: rendered) == .success,
                rendered.frameLength == size
            else {
                XCTFail("Missing manual input")
                return []
            }
            _ = converter.receive(rendered, into: &converted)
            remaining -= size
        }
        converter.finish(into: &converted)
        XCTAssertFalse(converter.failed)
        XCTAssertEqual(engine.manualRenderingSampleTime, AVAudioFramePosition(rate))
        return converted
    }

    func testDifferentInputProfilesAreIndependentAndPreserveSilence() throws {
        for (rate, expected) in [(48000, 0.21), (16000, -0.35), (44100, 0), (48000, 0.14)] {
            let values = try render(rate: Double(rate), amplitude: Float(expected))
            XCTAssertEqual(values.count, 16000)
            if expected == 0 {
                XCTAssertTrue(values.allSatisfy { $0 == 0 })
            } else {
                let center = values.dropFirst(128).dropLast(128)
                XCTAssertFalse(center.isEmpty)
                XCTAssertTrue(center.allSatisfy { abs(Double($0) - expected) < 0.005 })
            }
        }
    }
}
