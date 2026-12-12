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
        let start = mode == 0 ? frames : (mode == 1 ? 0 : frames - block)
        precondition(frames % block == 0)
        let capture = CaptureStorage()
        stage([0])
        var offset = 0
        let began = DispatchTime.now().uptimeNanoseconds
        while offset < frames {
            let input = offset < start ? silent : active
            input.withUnsafeBufferPointer { capture.append(contentsOf: $0) }
            offset += block
        }
        let stop = DispatchTime.now().uptimeNanoseconds
        let original = capture.take()
        precondition(original.count == frames)
        #if PRIOR_STORAGE
            let reason = original.withSamples {
                AudioProcessing.recordingError(
                    samples: $0, duration: Double(frames) / 16000, pushToTalk: false)
            }
        #else
            let reason = AudioProcessing.recordingError(
                samples: original, duration: Double(frames) / 16000, pushToTalk: false)
        #endif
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
                        let bytes = j < start ? zeros : signal
                        precondition(memcmp(ptr + j, bytes.baseAddress!, bytes.count) == 0)
                    }
                }
            }
        }
    }

    static func main() {
        let args = CommandLine.arguments
        run(Int(args[1])! * 16000, Int(args[2])!)
        stage([2])
    }
}
