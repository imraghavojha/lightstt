import AVFoundation
import XCTest

@testable import LightTTS

final class MicrophoneStreamTests: XCTestCase {
    // No output node or physical device. Feed mono/stereo buffers with endpoint
    // bursts through the same AVAudioConverter as a hardware tap.
    func testConversionPreservesBothEndsAndDrainsOnce() throws {
        for rate in [16000, 44100, 48000] {
            for channels: AVAudioChannelCount in [1, 2] {
                for silent in [false, true] {
                    let format = try XCTUnwrap(
                        AVAudioFormat(
                            standardFormatWithSampleRate: Double(rate), channels: channels))
                    let stream = try XCTUnwrap(MicrophoneStream(format))
                    let buffer = try XCTUnwrap(
                        AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096))
                    var pcm: [Float] = []
                    var offset = 0
                    while offset < rate {
                        let length = min(rate - offset, offset == 0 ? 4096 : 1024)
                        buffer.frameLength = AVAudioFrameCount(length)
                        for channel in 0..<Int(channels) {
                            for index in 0..<length {
                                let frame = offset + index
                                let sample: Float =
                                    frame < rate / 20 ? 0.5 : (frame >= rate - rate / 20 ? -0.5 : 0)
                                buffer.floatChannelData![channel][index] = silent ? 0 : sample
                            }
                        }
                        _ = stream.receive(buffer, into: &pcm)
                        offset += length
                    }
                    let before = pcm.count
                    stream.finish(into: &pcm)
                    print("Converted", rate, channels, silent, before, pcm.count)
                    XCTAssertFalse(stream.failed)
                    XCTAssertEqual(pcm.count, 16000)
                    if silent {
                        XCTAssertTrue(pcm.allSatisfy { $0 == 0 })
                    } else {
                        XCTAssertGreaterThan(pcm.prefix(300).max() ?? 0, 0.3)
                        XCTAssertLessThan(pcm.suffix(300).min() ?? 0, -0.3)
                    }
                    let result = pcm
                    stream.finish(into: &pcm)
                    XCTAssertNil(stream.receive(buffer, into: &pcm))
                    XCTAssertEqual(result, pcm)
                }
            }
        }
    }

    func testMidTakeFormatChangeIsExplicitFailure() throws {
        let first = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2))
        let second = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1))
        let stream = try XCTUnwrap(MicrophoneStream(first))
        let next = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: second, frameCapacity: 64))
        next.frameLength = 64
        var pcm: [Float] = []
        XCTAssertNil(stream.receive(next, into: &pcm))
        XCTAssertTrue(stream.failed)
        XCTAssertTrue(pcm.isEmpty)
    }
}
