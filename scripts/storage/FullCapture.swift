import AppKit
import CryptoKit

// Only appended to disposable release sources. Feed an exact number of
// synthetic stereo frames, then use the production converter, stop,
// metadata, private helper writer and archive writer. The realtime path
// and successful helper consumption are verified in separate jobs.
extension AudioCapture {
    private static func checkpoint(_ stage: Int, _ values: [Int] = []) {
        print("LAB capacity", [stage] + values)
        fflush(stdout)
        precondition(getchar() == 48 + Int32(stage))
    }

    static func trial(seconds: Int, loops: Int) {
        let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!
        let packet = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 512)!
        packet.frameLength = 512
        for ch in 0..<2 {
            for index in 0..<512 {
                packet.floatChannelData![ch][index] = Float(sin(Double(index + ch) * 0.206) * 0.5)
            }
        }
        let directory = FileManager.default.temporaryDirectory
        let output = try! PCMExchange.anonymousFile(in: directory)
        let helper = try! PCMExchange.anonymousFile(in: directory)
        defer {
            try? output.close()
            try? helper.close()
        }
        var hash = SHA256()
        var count = 0
        var elapsed: UInt64 = 0
        var stop: UInt64 = 0
        checkpoint(0)
        for round in 0..<loops {
            autoreleasepool {
                let n = seconds > 0 ? seconds : 1 + (round * 19) % 17
                let capture = AudioCapture { _ in }
                let begin = DispatchTime.now().uptimeNanoseconds
                var remaining = 48000 * n
                capture.stream = MicrophoneStream(format)!
                var total = 0
                while remaining > 0 {
                    autoreleasepool {
                        for _ in 0..<6 where remaining > 0 {
                            let frames = min(remaining, 512)
                            packet.frameLength = UInt32(frames)
                            _ = capture.stream!.receive(packet, into: &capture.samples)
                            remaining -= frames
                            total += 1
                        }
                    }
                }
                precondition(total == (48000 * n + 511) / 512)
                let stopping = DispatchTime.now().uptimeNanoseconds
                let audio = capture.stop()
                let end = DispatchTime.now().uptimeNanoseconds
                stop += end - stopping
                elapsed += end - begin
                precondition(!capture.interrupted && audio.count == 16000 * n)
                count += audio.count
                if round == loops - 1 {
                    checkpoint(1, [Int(elapsed / 1000), count, Int(stop / 1000)])
                }
                #if CAPTURE_REGIONS
                    audio.withSamples { frames in
                        hash.update(bufferPointer: UnsafeRawBufferPointer(frames))
                        verify(frames, seconds: n, output: output, helper: helper)
                    }
                #else
                    audio.withUnsafeBytes { hash.update(bufferPointer: $0) }
                    verify(audio, seconds: n, output: output, helper: helper)
                #endif
                if round == loops - 1 { withExtendedLifetime(audio) { checkpoint(2) } }
            }
        }
        checkpoint(3, hash.finalize().map(Int.init))
        usleep(1_500_000)
        checkpoint(4)
    }
    #if CAPTURE_REGIONS
        typealias Frames = UnsafeBufferPointer<Float>
    #else
        typealias Frames = [Float]
    #endif

    private static func verify(
        _ frames: Frames, seconds: Int, output: FileHandle, helper: FileHandle
    ) {
        precondition(
            AudioProcessing.recordingError(
                samples: frames, duration: Double(seconds), pushToTalk: false) == nil)
        let waveform = AudioProcessing.waveform(frames)
        precondition(waveform.count == 48 && waveform.allSatisfy { $0 > 0 })
        let segments = AudioProcessing.speechSegments(frames)
        precondition(segments.count == 1 && segments[0].end == Double(seconds))
        try! PCMExchange.write(frames, to: helper.fileDescriptor, check: {})
        precondition(try! helper.seekToEnd() == UInt64(frames.count * 4))
        try! helper.truncate(atOffset: 0)
        try! output.truncate(atOffset: 0)
        try! output.seek(toOffset: 0)
        try! RecordingWAV.write(frames, to: output)
        precondition(try! output.offset() == UInt64(frames.count * 4 + 44))
    }

    @MainActor static func runCost() {
        let env = ProcessInfo.processInfo.environment
        precondition(
            env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["GITHUB_ACTIONS"] == "true")
        DispatchQueue.global(qos: .userInitiated).async {
            trial(seconds: Int(env["SECONDS_IN"]!)!, loops: Int(env["LOOPS"]!)!)
            RunLoop.main.perform {
                MainActor.assumeIsolated { NSApplication.shared.terminate(nil) }
            }
        }
    }
}
