import AVFoundation

/// The render thread writes directly to the unused tail of a preallocated
/// planar buffer. The consumer sets frameLength only after acquiring the slot.
final class InputBlock {
    private let pcm: AVAudioPCMBuffer
    private let planes: UnsafePointer<UnsafeMutablePointer<Float>>
    private let list: UnsafeMutableAudioBufferListPointer
    private let capacity: UInt32
    private let channels: Int
    private(set) var length: UInt32 = 0
    private var lengths = [UInt32](repeating: 0, count: 128)
    private var count = 0
    #if LIGHTTTS_SOURCE_AUDIT
        func observe(_ observer: SourceCheck, frames: UInt32, time: AudioTimeStamp) {
            observer.observe(planes[0] + Int(length - frames), frames, time)
        }
    #endif
    var full: Bool { count == lengths.count }

    init?(format: AVAudioFormat, capacity: UInt32) {
        guard let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity),
            let planes = pcm.floatChannelData, !format.isInterleaved
        else { return nil }
        self.pcm = pcm
        self.planes = planes
        self.capacity = capacity
        channels = Int(format.channelCount)
        list = AudioBufferList.allocate(maximumBuffers: channels)
        list.unsafeMutablePointer.pointee.mNumberBuffers = format.channelCount
    }

    deinit { list.unsafeMutablePointer.deallocate() }

    func append(_ frames: UInt32, render: (UnsafeMutablePointer<AudioBufferList>) -> OSStatus)
        -> Bool
    {
        guard frames > 0, !full, frames <= capacity - length else { return false }
        let size = frames * 4
        for channel in list.indices {
            list[channel] = AudioBuffer(
                mNumberChannels: 1, mDataByteSize: size,
                mData: planes[channel].advanced(by: Int(length)))
        }
        guard render(list.unsafeMutablePointer) == noErr, list.count == channels
        else { return false }
        for channel in list.indices {
            let buffer = list[channel]
            guard
                buffer.mData == UnsafeMutableRawPointer(planes[channel].advanced(by: Int(length))),
                buffer.mNumberChannels == 1, buffer.mDataByteSize == size
            else { return false }
        }
        lengths[count] = frames
        count += 1
        length += frames
        return true
    }

    // Preserve each hardware boundary. The converter borrows its input
    // synchronously. Once a prefix is consumed, it is free space for the
    // next packet. That packet may be longer than the consumed prefix.
    func consume(_ use: (AVAudioPCMBuffer) -> Void) {
        var offset = 0
        for index in 0..<count {
            let frames = lengths[index]
            if offset != 0 {
                for channel in 0..<channels {
                    let start = planes[channel]
                    memmove(
                        start, start.advanced(by: offset), Int(frames) * MemoryLayout<Float>.stride)
                }
            }
            pcm.frameLength = frames
            use(pcm)
            offset += Int(frames)
        }
        count = 0
        length = 0
    }
}
