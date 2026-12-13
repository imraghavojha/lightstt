import Accelerate
import AVFoundation

@main enum Planes {
    static func main() {
        for channels in 1...2 {
            var bits = [UInt32]()
            for i in 0..<(4096 * channels) {
                bits.append(UInt32(truncatingIfNeeded: i &* 2654435761))
            }
            let outputs = AudioBufferList.allocate(maximumBuffers: channels)
            outputs.unsafeMutablePointer.pointee.mNumberBuffers = UInt32(channels)
            let data = UnsafeMutablePointer<UInt32>.allocate(capacity: 8192)
            defer {
                data.deallocate()
                outputs.unsafeMutablePointer.deallocate()
            }
            for n in 1...4096 {
                for c in 0..<channels {
                    outputs[c] = AudioBuffer(
                        mNumberChannels: 1, mDataByteSize: UInt32(4 * n),
                        mData: data.advanced(by: c * 4096))
                }
                bits.withUnsafeMutableBytes { raw in
                    var input = AudioBuffer(
                        mNumberChannels: UInt32(channels), mDataByteSize: UInt32(4 * n * channels),
                        mData: raw.baseAddress)
                    let ptr = outputs.unsafeMutablePointer
                    precondition(InputPlanes.copy(input, to: ptr, frames: UInt32(n)) == noErr)
                    input.mDataByteSize -= 1
                    precondition(InputPlanes.copy(input, to: ptr, frames: UInt32(n)) != noErr)
                    input.mDataByteSize += 1
                    input.mNumberChannels = UInt32(3 - channels)
                    precondition(InputPlanes.copy(input, to: ptr, frames: UInt32(n)) != noErr)
                    input.mNumberChannels = UInt32(channels)
                    input.mData = nil
                    precondition(InputPlanes.copy(input, to: ptr, frames: UInt32(n)) != noErr)
                }
                for c in 0..<channels {
                    for i in 0..<n {
                        precondition(bits[i * channels + c] == data[c * 4096 + i])
                    }
                }
            }
        }
        print("PASS 8192 bit-exact mono/stereo callbacks and 24576 malformed callbacks")
    }
}
