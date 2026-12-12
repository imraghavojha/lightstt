import AVFoundation
import XCTest

@testable import LightTTS

final class InputBlockTests: XCTestCase {
    /// Every channel, boundary and floating-point bit survives reuse. The
    /// second packet is larger than all previously consumed space.
    func testLargerPacketOverlapsAlreadyConsumedPrefix() throws {
        let lengths: [UInt32] = [1, 4096, 7, 1025, 19, 2, 4050]
        let total = lengths.reduce(0, +)
        for channels in 1...2 {
            let format = try XCTUnwrap(
                AVAudioFormat(
                    standardFormatWithSampleRate: 48_000, channels: UInt32(channels)))
            let block = try XCTUnwrap(InputBlock(format: format, capacity: total))
            for pass in 0..<4 {
                func sample(_ channel: Int, _ offset: Int) -> Float {
                    Float(
                        bitPattern: UInt32(100_000 * pass + 20_000 * channel + offset) ^ 0xBF00_0000
                    )
                }
                var offset = 0
                for frames in lengths {
                    XCTAssertTrue(
                        block.append(frames) { list in
                            let planes = UnsafeMutableAudioBufferListPointer(list)
                            XCTAssertEqual(planes.count, channels)
                            for c in 0..<channels {
                                let base = planes[c].mData!.assumingMemoryBound(to: Float.self)
                                XCTAssertEqual(planes[c].mDataByteSize, frames * 4)
                                for i in 0..<Int(frames) { base[i] = sample(c, offset + i) }
                            }
                            return noErr
                        })
                    offset += Int(frames)
                }
                XCTAssertFalse(
                    block.append(1) { _ in
                        XCTFail("rendered past capacity")
                        return noErr
                    })
                offset = 0
                var seen: [UInt32] = []
                block.consume { packet in
                    seen.append(packet.frameLength)
                    for c in 0..<channels {
                        let plane = packet.floatChannelData![c]
                        for i in 0..<Int(packet.frameLength) {
                            XCTAssertEqual(plane[i].bitPattern, sample(c, offset + i).bitPattern)
                        }
                    }
                    offset += Int(packet.frameLength)
                }
                XCTAssertEqual(seen, lengths)
                XCTAssertEqual(block.length, 0)
                block.consume { _ in XCTFail("packet delivered again") }
            }
        }
    }

    func testCorruptLastRenderKeepsOnlyPriorValidatedSamples() throws {
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        for mode in 0...4 {
            let block = try XCTUnwrap(InputBlock(format: format, capacity: 32))
            XCTAssertTrue(
                block.append(10) { list in
                    list.pointee.mBuffers.mData!.assumingMemoryBound(to: Float.self).update(
                        repeating: -0.75, count: 10)
                    return noErr
                })
            XCTAssertFalse(
                block.append(17) { list in
                    switch mode {
                    case 0: list.pointee.mNumberBuffers = 2
                    case 1: list.pointee.mBuffers.mData = nil
                    case 2: list.pointee.mBuffers.mDataByteSize -= 1
                    case 3: list.pointee.mBuffers.mNumberChannels = 2
                    default: return -1
                    }
                    return noErr
                })
            XCTAssertEqual(block.length, 10)
            var samples = [Float]()
            block.consume { view in
                samples += Array(
                    UnsafeBufferPointer(
                        start: view.floatChannelData![0], count: Int(view.frameLength)))
            }
            XCTAssertEqual(samples, [Float](repeating: -0.75, count: 10))
        }
    }
}
