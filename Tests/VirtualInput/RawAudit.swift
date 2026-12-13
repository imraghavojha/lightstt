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

    // This read happens on the consumer after sealing, never on the IO thread.
    // Reject a missing witness even if the tone itself passed.
    private func readSource(_ index: Int) -> [Int] {
        let uid = ("org.lighttts.ci.signal." + String(index)) as CFString
        var key = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyTranslateUIDToDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var device: AudioObjectID = 0
        var size: UInt32 = 4
        let lookup = withUnsafePointer(to: uid) {
            AudioObjectGetPropertyData(
                AudioObjectID(kAudioObjectSystemObject), &key,
                UInt32(MemoryLayout<CFString>.size), $0, &size, &device)
        }
        precondition(lookup == noErr && device != 0)
        key.mSelector = 0x6c74_7261
        var value = "" as CFString
        size = UInt32(MemoryLayout<CFString>.size)
        let status = withUnsafeMutablePointer(to: &value) {
            AudioObjectGetPropertyData(device, &key, 0, nil, &size, $0)
        }
        precondition(status == noErr)
        let fields = (value as String).split(separator: " ")
        let numbers = fields.compactMap { Int($0) }
        precondition(fields.count == 8 && numbers.count == fields.count)
        return numbers
    }

    func check(index: Int, format: AVAudioFormat, clock: InputClock, audio: PCM16k) {
        let rate = Double(Signature.rates[index])
        let tone = [500.0, 1250, 750, 875, 0][index]
        // Every point on a sinusoid is determined by the preceding two.
        // This detects phase breaks without knowing the driver's first tick.
        // Allow much more than the fixture's 16-bit quantization error.
        let coefficient = Float(2 * cos(2 * Double.pi * tone / rate))
        let stream = MicrophoneStream(format)!
        // Never let converter retention affect the reference and the candidate
        // in the same way. Keep every packet immutable through the final drain.
        var immutable = [AVAudioPCMBuffer]()
        immutable.reserveCapacity(packets)
        var offset = 0
        var reference = [Float]()
        var jumps = 0
        var largest = 0
        var lastJump = 0
        var lastDelta = 0
        var broken = 0
        var coincident = 0
        var interior = 0
        for p in 0..<packets {
            let n = lengths[p]
            let gap = p == 0 ? 0 : positions[p] - positions[p - 1] - Double(lengths[p - 1])
            let jumped = gap.isFinite && abs(gap) >= 1
            if jumped {
                jumps += 1
                lastJump = Int(positions[p])
                lastDelta = Int(gap)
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
            let scratch = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: UInt32(n))!
            immutable.append(scratch)
            scratch.frameLength = UInt32(n)
            for c in 0..<Int(format.channelCount) {
                scratch.floatChannelData![c].update(
                    from: samples.baseAddress! + c * Self.capacity + offset, count: n)
            }
            _ = stream.receive(scratch, into: &reference)
            offset += n
        }
        withExtendedLifetime(immutable) { stream.finish(into: &reference) }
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
        let source = readSource(index)
        let first = positions[0].isFinite ? Int(positions[0]) : 0
        let last = positions[packets - 1]
        let end = last.isFinite ? Int(last) + lengths[packets - 1] : 0
        print("LAB signals.source", [index, first, end, lastJump, lastDelta] + source)
        print("LAB signals.raw", report)
        fflush(stdout)
        precondition(exact && caught)
    }
}
