import AppKit
import CryptoKit

// Compiled only into temporary release builds. Feed converted packets to the
// same array and exercise the production stop/archive path synchronously.
extension AudioCapture {
    static func trial(seconds: Int, loops: Int, reserve: Int) {
        let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!
        let block = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 512)!
        block.frameLength = 512
        for ch in 0..<2 {
            for frame in 0..<512 {
                block.floatChannelData![ch][frame] = Float(sin(Double(frame + ch) * 0.206) * 0.5)
            }
        }
        let file = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(
            UUID().uuidString)
        precondition(FileManager.default.createFile(atPath: file.path, contents: nil))
        defer { try? FileManager.default.removeItem(at: file) }
        let output = try! FileHandle(forWritingTo: file)
        defer { try? output.close() }
        func event(_ id: Int, _ data: [Int] = []) {
            print("LAB capacity", [id] + data)
            fflush(stdout)
            precondition(getchar() == 48 + Int32(id))
        }
        var hash = SHA256()
        var count = 0
        var elapsed = 0
        var maximum = 0
        event(0)
        for round in 0..<loops {
            autoreleasepool {
                let n = seconds > 0 ? seconds : 1 + (round * 19) % 17
                let capture = AudioCapture { _ in }
                let start = DispatchTime.now().uptimeNanoseconds
                var remaining = 48000 * n
                capture.stream = MicrophoneStream(format)!
                if reserve > 0 { capture.samples.reserveCapacity(reserve * 16000) }
                var i = 0
                while remaining > 0 {
                    autoreleasepool {
                        for _ in 0..<6 where remaining > 0 {
                            let frames = min(remaining, 512)
                            block.frameLength = UInt32(frames)
                            _ = capture.stream!.receive(block, into: &capture.samples)
                            remaining -= frames
                            i += 1
                        }
                    }
                }
                precondition(i == (48000 * n + 511) / 512)
                let result = capture.stop()
                elapsed += Int(DispatchTime.now().uptimeNanoseconds - start) / 1000
                precondition(!capture.interrupted && result.count == 16000 * n)
                count += result.count
                maximum = max(maximum, result.capacity)
                if round == loops - 1 { event(1, [elapsed, count, maximum]) }
                result.withUnsafeBytes { hash.update(bufferPointer: $0) }
                precondition(
                    AudioProcessing.recordingError(
                        samples: result, duration: Double(n), pushToTalk: false) == nil)
                let waveform = AudioProcessing.waveform(result)
                precondition(waveform.count == 48 && waveform.allSatisfy { $0 > 0 })
                let segments = AudioProcessing.speechSegments(result)
                precondition(segments.count == 1 && segments[0].end == Double(n))
                try! output.truncate(atOffset: 0)
                try! output.seek(toOffset: 0)
                try! RecordingWAV.write(result, to: output)
                precondition(try! output.offset() == UInt64(result.count * 4 + 44))
                if round == loops - 1 { event(2) }
            }
        }
        let digest = hash.finalize().map(Int.init)
        event(3, digest)
        usleep(1_500_000)
        event(4)
        let start = DispatchTime.now().uptimeNanoseconds
        let purged = malloc_zone_pressure_relief(nil, 0)
        event(5, [Int(purged), Int((DispatchTime.now().uptimeNanoseconds - start)/1000)])
        usleep(500_000)
        event(6)
    }
}

extension AudioCapture {
    @MainActor static func runCost() {
        let env = ProcessInfo.processInfo.environment
        guard env["RUNNER_ENVIRONMENT"] == "github-hosted" else { exit(75) }
        DispatchQueue.global(qos: .userInitiated).async {
            trial(
                seconds: Int(env["SECONDS_IN"]!)!, loops: Int(env["LOOPS"]!)!,
                reserve: Int(env["RESERVE"]!)!)
            RunLoop.main.perform {
                MainActor.assumeIsolated { NSApplication.shared.terminate(nil) }
            }
        }
    }
}
