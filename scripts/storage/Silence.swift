import Foundation

/// Exercise capture and the actual Stop validation without a microphone,
/// UI, archive or model. External samples precede the full oracle read.
@main
enum Silence {
    static func stage(_ values: [Int]) {
        print(values)
        fflush(stdout)
        precondition(getchar() == 46)
    }

    @inline(never)
    static func run(_ frames: Int, _ mode: Int) {
        let block = 512
        let silent = [Float](repeating: 0, count: block)
        let active = (0..<block).map { Float($0 - 256) / 512 }
        func isSilent(_ frame: Int) -> Bool {
            switch mode {
            case 0: return true
            case 1: return false
            case 2: return frame < frames - block
            case 3: return frame >= block && frame < frames - block
            case 4: return (frame / block) % 256 >= 128
            case 5: return (frame / block) % 25 == 0
            default: preconditionFailure()
            }
        }
        precondition(frames % block == 0)
        let capture = CaptureStorage()
        stage([0])
        var offset = 0
        let began = DispatchTime.now().uptimeNanoseconds
        while offset < frames {
            let input = isSilent(offset) ? silent : active
            input.withUnsafeBufferPointer { capture.append(contentsOf: $0) }
            offset += block
        }
        let stop = DispatchTime.now().uptimeNanoseconds
        let original = capture.take()
        precondition(original.count == frames)
        let reason = AudioProcessing.recordingError(
            samples: original, duration: Double(frames) / 16000, pushToTalk: false)
        let end = DispatchTime.now().uptimeNanoseconds
        precondition(
            (mode == 0 && reason?.contains("silent") == true) || (mode != 0 && reason == nil))
        stage([1, frames, Int(stop - began), Int(end - stop)])
        // Independently demand every byte including the implicit prefix.
        original.withSamples { pcm in
            guard let ptr = pcm.baseAddress else { preconditionFailure() }
            silent.withUnsafeBytes { zeros in
                active.withUnsafeBytes { signal in
                    for j in stride(from: 0, to: frames, by: block) {
                        let bytes = isSilent(j) ? zeros : signal
                        precondition(memcmp(ptr + j, bytes.baseAddress!, bytes.count) == 0)
                    }
                }
            }
        }
        // Keep the mapping alive until the external sampler has read
        // peak usage and the footprint after touching every sample.
        withExtendedLifetime(original) { stage([2]) }
    }

    static func main() {
        let args = CommandLine.arguments
        run(Int(args[1])! * 16000, Int(args[2])!)
    }
}
