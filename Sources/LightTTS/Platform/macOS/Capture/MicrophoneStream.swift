import AVFoundation
import Accelerate

protocol MicrophoneSink {
    mutating func store(_ frames: UnsafeBufferPointer<Float>)
}

extension Array: MicrophoneSink where Element == Float {
    mutating func store(_ frames: UnsafeBufferPointer<Float>) { append(contentsOf: frames) }
}

/// One converter per hardware stream. The audio tap and stop boundary serialize access.
/// Reuse the scratch buffer and drain the resampler's delayed frames exactly once.
final class MicrophoneStream {
    private let format: AVAudioFormat
    private final class Conversion {
        final class Supply {
            var input: AVAudioPCMBuffer?
            var delivered = false
            var broken = false
            private var scratch: AVAudioPCMBuffer?

            // AVAudioConverter may return before consuming the excess.
            // The next call to this block releases the previous input, so a
            // single reusable buffer suffices even for successive long packets.
            func provide(_ buffer: AVAudioPCMBuffer, requested: AVAudioPacketCount)
                -> AVAudioPCMBuffer?
            {
                let frames = buffer.frameLength
                guard frames >= requested else { return buffer }
                if scratch == nil || scratch!.frameCapacity < frames {
                    scratch = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: frames)
                }
                guard let scratch else { return nil }
                scratch.frameLength = frames
                let target = UnsafeMutableAudioBufferListPointer(scratch.mutableAudioBufferList)
                let source = UnsafeMutableAudioBufferListPointer(
                    UnsafeMutablePointer(mutating: buffer.audioBufferList))
                guard target.count == source.count else { return nil }
                for plane in source.indices {
                    guard let to = target[plane].mData, let from = source[plane].mData,
                        target[plane].mDataByteSize == source[plane].mDataByteSize
                    else { return nil }
                    to.copyMemory(from: from, byteCount: Int(source[plane].mDataByteSize))
                }
                return scratch
            }
        }
        let supply = Supply()
        let read: AVAudioConverterInputBlock
        var longest: AVAudioFrameCount = 0
        let converter: AVAudioConverter
        var output: AVAudioPCMBuffer
        init?(_ format: AVAudioFormat) {
            guard
                let target = AVAudioFormat(
                    commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1,
                    interleaved: false),
                let converter = AVAudioConverter(from: format, to: target),
                let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: 2048)
            else { return nil }
            self.converter = converter
            self.output = output
            let packet = supply
            read = { requested, status in
                guard let input = packet.input else {
                    status.pointee = .endOfStream
                    return nil
                }
                if packet.delivered {
                    status.pointee = .noDataNow
                    return nil
                }
                packet.delivered = true
                guard let offered = packet.provide(input, requested: requested) else {
                    status.pointee = .noDataNow
                    packet.broken = true
                    return nil
                }
                status.pointee = .haveData
                return offered
            }
        }
    }
    private var conversion: Conversion?
    private var received = false
    private var finished = false
    private(set) var failed = false

    init?(_ format: AVAudioFormat) {
        guard format.sampleRate.isFinite, format.sampleRate > 0, format.channelCount > 0
        else { return nil }
        self.format = format
        // 16 kHz mono inputs need no converter or scratch buffer unless
        // a large packet requires the converter's staging behavior.
        if format.commonFormat != .pcmFormatFloat32 || format.sampleRate != 16000
            || format.channelCount != 1 || format.isInterleaved
        {
            guard let initial = Conversion(format) else { return nil }
            conversion = initial
        }
    }

    func receive<Sink: MicrophoneSink>(_ buffer: AVAudioPCMBuffer, into samples: inout Sink)
        -> Float?
    {
        let frames = buffer.frameLength
        guard !finished, !failed, frames > 0 else { return nil }
        let actual = buffer.format
        guard actual === format || actual == format else {
            failed = true
            return nil
        }
        // Even a nominally identical converter may stage a large callback
        // across two meter updates. Once buffering starts, stay on that path
        // through Stop so later callbacks can never overtake delayed audio.
        received = true
        if conversion == nil {
            if frames <= 1024, let data = buffer.floatChannelData?[0] {
                return append(data, count: Int(frames), into: &samples)
            }
            conversion = Conversion(format)
        }
        guard let pipeline = conversion else {
            failed = true
            return nil
        }
        // The required output capacity is monotonic in the input frame
        // count. Recalculate it only when a longer packet arrives.
        if frames > pipeline.longest {
            let capacity = ceil(Double(frames) * 16000 / format.sampleRate) + 128
            if capacity > Double(pipeline.output.frameCapacity) {
                guard capacity < Double(UInt32.max),
                    let larger = AVAudioPCMBuffer(
                        pcmFormat: pipeline.converter.outputFormat,
                        frameCapacity: AVAudioFrameCount(capacity))
                else {
                    failed = true
                    return nil
                }
                pipeline.output = larger
            }
            pipeline.longest = frames
        }
        return convert(buffer, using: pipeline, into: &samples)
    }

    func finish<Sink: MicrophoneSink>(into samples: inout Sink) {
        guard !finished else { return }
        // Stop may win the race with the very first packet. Closing an
        // empty stream is just as final as draining a busy resampler.
        finished = true
        defer { conversion = nil }
        if !failed, received, let conversion { _ = convert(nil, using: conversion, into: &samples) }
    }

    static func meter(_ data: UnsafePointer<Float>, count: Int) -> Float {
        var rms: Float = 0
        vDSP_rmsqv(data, 1, &rms, vDSP_Length(count))
        return rms
    }

    private func append<Sink: MicrophoneSink>(
        _ data: UnsafePointer<Float>, count: Int, into samples: inout Sink
    )
        -> Float?
    {
        guard count > 0 else { return nil }
        let rms = Self.meter(data, count: count)
        guard rms.isFinite else {
            failed = true
            return nil
        }
        samples.store(UnsafeBufferPointer(start: data, count: count))
        return min(1, rms * 8)
    }

    private func convert<Sink: MicrophoneSink>(
        _ input: AVAudioPCMBuffer?, using pipeline: Conversion, into samples: inout Sink
    )
        -> Float?
    {
        var error: NSError?
        let output = pipeline.output
        output.frameLength = 0
        let packet = pipeline.supply
        packet.input = input
        packet.delivered = false
        let status = pipeline.converter.convert(
            to: output, error: &error, withInputFrom: pipeline.read)
        packet.input = nil
        guard !packet.broken, error == nil, status != .error, let data = output.floatChannelData?[0]
        else {
            failed = true
            return nil
        }
        return append(data, count: Int(output.frameLength), into: &samples)
    }
}
