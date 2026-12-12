import AVFoundation
import CoreAudio
import LightTTSRuntime

/// Hosted test only. Snapshot the planar frames immediately after render,
/// before handing a packet to the consumer. Never allocate in append().
/// Revisit that snapshot only after the hardware writer has been sealed.
final class RawAudit {
    private static let capacity = 262_144
    private let samples = UnsafeMutableBufferPointer<Float>.allocate(
        capacity: RawAudit.capacity * 2)
    private var lengths = [Int](repeating: 0, count: 4096)
    private var positions = [Double](repeating: .nan, count: 4096)
    private var packets = 0
    private var count = 0

    init() { samples.initialize(repeating: 0) }
    deinit { samples.deallocate() }

    func append(
        _ data: UnsafePointer<UnsafeMutablePointer<Float>>, offset: UInt32, channels: Int,
        frames: UInt32, stamp: AudioTimeStamp
    ) {
        let n = Int(frames)
        precondition(packets < lengths.count && channels <= 2 && count + n <= Self.capacity)
        for i in 0..<channels {
            (samples.baseAddress! + i * Self.capacity + count).update(
                from: data[i] + Int(offset), count: n)
        }
        lengths[packets] = n
        if stamp.mFlags.contains(.sampleTimeValid) { positions[packets] = stamp.mSampleTime }
        count += n
        packets += 1
    }

    func check(index: Int, format: AVAudioFormat, clock: InputClock, audio: PCM16k) {
        let rate = Double(Signature.rates[index])
        let tone = [500.0, 1250, 750, 875, 0][index]
        // Every point on a sinusoid is determined by the preceding two.
        // This detects phase breaks without knowing the driver's first tick.
        // Allow much more than the fixture's 16-bit quantization error.
        let coefficient = Float(2 * cos(2 * Double.pi * tone / rate))
        let stream = MicrophoneStream(format)!
        let scratch = AVAudioPCMBuffer(
            pcmFormat: format, frameCapacity: UInt32(lengths.max()!))!
        var offset = 0
        var reference = [Float]()
        var jumps = 0
        var largest = 0
        var broken = 0
        var coincident = 0
        var interior = 0
        for p in 0..<packets {
            let n = lengths[p]
            let gap = p == 0 ? 0 : positions[p] - positions[p - 1] - Double(lengths[p - 1])
            let jumped = gap.isFinite && abs(gap) >= 1
            if jumped {
                jumps += 1
                largest = max(largest, Int(min(1_000_000, abs(gap))))
            }
            var mismatch = false
            for i in min(offset + n, max(2, offset))..<(offset + n) {
                let residual = samples[i] + samples[i - 2] - coefficient * samples[i - 1]
                if abs(residual) > 0.001 {
                    if i < offset + 2 { mismatch = true } else { interior += 1 }
                }
            }
            if mismatch {
                broken += 1
                if jumped { coincident += 1 }
            }
            scratch.frameLength = UInt32(n)
            for c in 0..<Int(format.channelCount) {
                scratch.floatChannelData![c].update(
                    from: samples.baseAddress! + c * Self.capacity + offset, count: n)
            }
            _ = stream.receive(scratch, into: &reference)
            offset += n
        }
        stream.finish(into: &reference)
        precondition(!stream.failed && offset == count)
        func matches() -> Bool {
            audio.withSamples { actual in
                reference.withUnsafeBufferPointer { control in
                    actual.count == control.count && actual.count > 0
                        && memcmp(actual.baseAddress!, control.baseAddress!, actual.count * 4) == 0
                }
            }
        }
        let exact = matches()
        let i = reference.count / 2
        reference[i] = Float(bitPattern: reference[i].bitPattern ^ 1)
        let caught = !matches()
        let report = [
            index, packets, count, jumps, largest, clock.longest.rawValue, broken, coincident,
            interior, exact ? 1 : 0, caught ? 1 : 0,
        ]
        print("LAB signals.raw", report)
        fflush(stdout)
        precondition(exact && caught)
    }
}
