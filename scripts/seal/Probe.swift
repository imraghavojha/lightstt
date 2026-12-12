import AVFoundation
import AppKit
import AudioToolbox
import CoreAudio
import Foundation

// Directly exercise each revision's capture implementation on the hosted devices.
// No file source, transcript, model, output device, history or clipboard.
enum SealProbe {
    private static let lock = NSLock()
    private static var match = false
    private static var levels = 0
    private static var first: UInt64 = 0
    private static var gap = 0
    static func clock(_ advanced: Bool, _ reversed: Bool) {
        lock.withLock { gap = (advanced ? 1 : 0) | (reversed ? 2 : 0) }
    }
    static func readback(_ unit: AudioUnit?, _ uid: String) {
        var device = AudioDeviceID(0)
        var bytes: UInt32 = 4
        guard let unit,
            AudioUnitGetProperty(
                unit, kAudioOutputUnitProperty_CurrentDevice,
                kAudioUnitScope_Global, 0, &device, &bytes) == noErr
        else { return }
        observe(device, uid)
    }
    static func observe(_ id: AudioDeviceID?, _ uid: String) {
        let verified =
            id != nil && id == AudioSettings.device(for: uid, scope: kAudioDevicePropertyScopeInput)
        lock.withLock { match = verified }
    }
    static func report(_ stage: Int, _ fields: [UInt64]) {
        print("POINT", stage, fields.map(String.init).joined(separator: " "))
        fflush(stdout)
    }
    static func now() -> UInt64 { DispatchTime.now().uptimeNanoseconds }
    static func mark(_ n: Int) { report(n, [now()]) }
    @MainActor static func measure() async {
        let env = ProcessInfo.processInfo.environment
        guard env["RUNNER_ENVIRONMENT"] == "github-hosted", env["VIRTUAL_RUNNER"] == "yes",
            env["LIGHTTTS_TEST_AUDIO"] == nil, env["LIGHTTTS_TEST_WAV"] == nil,
            AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        else { exit(3) }
        report(0, [1])
        while let line = await nextLine(), let i = Int(line) {
            precondition((0...5).contains(i))
            let uid = "org.lighttts.ci.signal." + String(i)
            lock.withLock {
                gap = 0
                match = false
                levels = 0
                first = 0
            }
            let capture = AudioCapture { _ in
                lock.withLock {
                    if levels == 0 { first = now() }
                    levels += 1
                }
            }
            mark(1)
            do {
                #if LEGACY
                    try capture.start(deviceUID: uid)
                #else
                    _ = try await capture.open(deviceUID: uid, disconnected: { exit(11) })
                #endif
            } catch { exit(17) }
            report(2, [now(), lock.withLock { match ? 1 : 0 }])
            let command = await nextLine()
            precondition(command == "S")
            let stop = now()
            #if LEGACY
                let audio = capture.stop()
            #else
                capture.seal()
                let audio = await withCheckedContinuation { resume in
                    capture.finish { resume.resume(returning: $0.samples) }
                }
                precondition(!capture.interrupted)
            #endif
            let result = now()
            let observed = lock.withLock { [UInt64(levels), first, UInt64(gap)] }
            let signature =
                i < 5
                ? audio.withUnsafeBufferPointer {
                    Signature.measure(
                        $0, expected: i, frames: $0.count * Signature.rates[i] / 16000)
                } : []
            report(
                3,
                [stop, result, UInt64(audio.count), UInt64(audio.filter { $0 != 0 }.count)]
                    + observed + signature.map { UInt64(max(0, $0)) })
        }
        exit(0)
    }
    static func nextLine() async -> String? {
        await Task.detached(priority: .userInitiated) { readLine() }.value
    }
}
