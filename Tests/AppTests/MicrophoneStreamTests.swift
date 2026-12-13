import AVFoundation
import XCTest

@testable import LightTTS

final class MicrophoneStreamTests: XCTestCase {
    func testStopBeforeFirstPacketRejectsLateInput() throws {
        for hz in [8_000, 16_000, 24_000, 44_100, 48_000] {
            let format = try XCTUnwrap(
                AVAudioFormat(standardFormatWithSampleRate: Double(hz), channels: 1))
            for count in [64, 512, 4096] {
                let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096))
                buffer.frameLength = AVAudioFrameCount(count)
                buffer.floatChannelData![0].update(repeating: 0.25, count: count)
                let stream = try XCTUnwrap(MicrophoneStream(format))
                var pcm: [Float] = []
                stream.finish(into: &pcm)
                XCTAssertNil(stream.receive(buffer, into: &pcm))
                stream.finish(into: &pcm)
                XCTAssertTrue(pcm.isEmpty)
                XCTAssertFalse(stream.failed)
            }
        }
    }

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

extension MicrophoneStreamTests {
    func testCanonicalBypassAndDelayedLargePacketsShareOneOrderedStream() throws {
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1))
        let stream = try XCTUnwrap(MicrophoneStream(format))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 8192))
        let data = try XCTUnwrap(buffer.floatChannelData?[0])
        var expected = [Float]()
        var pcm = [Float]()
        for frames in [7, 512, 1024, 113, 4800, 1, 128, 8192, 1024, 31] {
            buffer.frameLength = AVAudioFrameCount(frames)
            for i in 0..<frames {
                data[i] = Float((expected.count &* 31) % 8191) / 8192
                expected.append(data[i])
            }
            let start = pcm.count
            let meter = stream.receive(buffer, into: &pcm)
            if let meter {
                let rms = sqrt(pcm[start...].reduce(0) { $0 + $1 * $1 } / Float(pcm.count - start))
                XCTAssertEqual(meter, min(1, rms * 8), accuracy: 0.0001)
            }
        }
        stream.finish(into: &pcm)
        stream.finish(into: &pcm)
        XCTAssertFalse(stream.failed)
        XCTAssertEqual(pcm.count, expected.count)
        XCTAssertTrue(pcm.elementsEqual(expected))
    }

    func testBadBufferPreservesOnlyVerifiedPrefix() throws {
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1))
        for corrupt in [Float.nan, Float.infinity, -Float.infinity] {
            let stream = try XCTUnwrap(MicrophoneStream(format))
            let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 512))
            let data = try XCTUnwrap(buffer.floatChannelData?[0])
            data.update(repeating: 0.05, count: 512)
            buffer.frameLength = 512
            var pcm = [Float]()
            let level = try XCTUnwrap(stream.receive(buffer, into: &pcm))
            XCTAssertEqual(level, 0.4, accuracy: 0.0001)
            data[17] = corrupt
            XCTAssertNil(stream.receive(buffer, into: &pcm))
            stream.finish(into: &pcm)
            XCTAssertTrue(stream.failed)
            XCTAssertTrue(pcm.count == 512 && pcm.allSatisfy { $0 == 0.05 })
        }
    }

    // The existing endpoint tests pass even when the middle of a reused
    // 4,800-frame callback has been replaced with bytes from the next one.
    // Run two independent converters and invalidate each returned buffer
    // immediately in just one of them.
    func testReturnedPacketStorageCanBeOverwrittenImmediately() throws {
        for rate in [8000, 16000, 24000, 44100, 48000, 96000] {
            for channels: AVAudioChannelCount in [1, 2] {
                for count in [4800, 7680] {
                    let format = try XCTUnwrap(
                        AVAudioFormat(
                            standardFormatWithSampleRate: Double(rate), channels: channels))
                    let expected = try XCTUnwrap(MicrophoneStream(format))
                    let candidate = try XCTUnwrap(MicrophoneStream(format))
                    let reused = try XCTUnwrap(
                        AVAudioPCMBuffer(
                            pcmFormat: format, frameCapacity: UInt32(count)))
                    var stable = [AVAudioPCMBuffer]()
                    var actual = [Float]()
                    var reference = [Float]()
                    var offset = 0
                    while offset < rate * 2 {
                        let frozen = try XCTUnwrap(
                            AVAudioPCMBuffer(
                                pcmFormat: format, frameCapacity: UInt32(count)))
                        stable.append(frozen)
                        let length = min(count, rate * 2 - offset)
                        frozen.frameLength = UInt32(length)
                        reused.frameLength = UInt32(length)
                        for c in 0..<Int(channels) {
                            let values = frozen.floatChannelData![c]
                            for i in 0..<length {
                                values[i] = Float(((offset + i) * (c + 3)) % 401 - 200) / 2048
                            }
                            reused.floatChannelData![c].update(from: values, count: length)
                        }
                        let sample = expected.receive(frozen, into: &reference)
                        XCTAssertEqual(candidate.receive(reused, into: &actual), sample)
                        for c in 0..<Int(channels) {
                            reused.floatChannelData![c].update(repeating: 0.95, count: length)
                        }
                        offset += length
                    }
                    withExtendedLifetime(stable) { expected.finish(into: &reference) }
                    candidate.finish(into: &actual)
                    let label = "rate \(rate), channels \(channels), packet \(count)"
                    XCTAssertFalse(candidate.failed || expected.failed, label)
                    XCTAssertEqual(reference.count, 32000, label)
                    XCTAssertTrue(
                        actual.elementsEqual(reference, by: { $0.bitPattern == $1.bitPattern }),
                        label)
                }
            }
        }
    }

    func testOddBluetoothAndHardwarePacketsPreserveEndpoints() throws {
        for rate in [8000, 16000, 24000, 32000, 44100, 48000, 96000] {
            for packet in [113, 4800] {
                let format = try XCTUnwrap(
                    AVAudioFormat(standardFormatWithSampleRate: Double(rate), channels: 1))
                let stream = try XCTUnwrap(MicrophoneStream(format))
                let buffer = try XCTUnwrap(
                    AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(packet)))
                let data = try XCTUnwrap(buffer.floatChannelData?[0])
                var pcm: [Float] = []
                var remaining = rate
                while remaining > 0 {
                    let count = min(remaining, packet)
                    buffer.frameLength = AVAudioFrameCount(count)
                    data.update(repeating: remaining == rate ? 0.2 : -0.2, count: count)
                    _ = stream.receive(buffer, into: &pcm)
                    remaining -= count
                }
                stream.finish(into: &pcm)
                XCTAssertFalse(stream.failed)
                XCTAssertEqual(pcm.count, 16000)
                XCTAssertGreaterThan(pcm.prefix(120).max() ?? 0, 0.1)
                XCTAssertLessThan(pcm.suffix(120).min() ?? 0, -0.1)
            }
        }
    }
}
