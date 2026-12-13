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
            enum State { case waiting, borrowed, returned }
            var state = State.waiting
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
            read = { _, status in
                guard let input = packet.input else {
                    status.pointee = .endOfStream
                    return nil
                }
                if packet.state != .waiting {
                    packet.state = .returned
                    status.pointee = .noDataNow
                    return nil
                }
                packet.state = .borrowed
                status.pointee = .haveData
                return input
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
        let output = pipeline.output
        let packet = pipeline.supply
        packet.input = input
        packet.state = .waiting
        defer { packet.input = nil }
        // The converter may still read its input after returning a full
        // output buffer. Drain until it requests more input or reaches EOF
        // before the capture queue can reuse the input's channel storage.
        var total = 0
        var rms: Float = 0
        for _ in 0..<4 {
            var error: NSError?
            output.frameLength = 0
            let status = pipeline.converter.convert(
                to: output, error: &error, withInputFrom: pipeline.read)
            guard error == nil, status != .error, let data = output.floatChannelData?[0] else {
                break
            }
            let n = Int(output.frameLength)
            if n > 0 {
                let level = Self.meter(data, count: n)
                guard level.isFinite else { break }
                if total == 0 {
                    rms = level
                } else {
                    rms = sqrt(
                        (rms * rms * Float(total) + level * level * Float(n)) / Float(total + n))
                }
                total += n
                samples.store(UnsafeBufferPointer(start: data, count: n))
            }
            if status == .haveData {
                guard n > 0 else { break }
                continue
            }
            guard input == nil ? status == .endOfStream : packet.state == .returned else { break }
            return total == 0 ? nil : min(1, rms * 8)
        }
        failed = true
        return nil
    }
}
