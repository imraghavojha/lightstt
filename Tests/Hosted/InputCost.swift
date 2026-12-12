import AVFoundation
import AppKit
import AudioToolbox
import CoreAudio

/// Release measurement fixture. The parent samples this process externally.
/// No signal contents leave the app and there is no helper or history write.
enum InputCost {
    static func event(_ stage: Int, _ frames: Int = 0) {
        print("LAB live", stage, frames)
        fflush(stdout)
    }

    static func checkDevice(_ device: AudioDeviceID?) {
        guard let device, device != kAudioObjectUnknown,
            AudioSettings.device(for: "", scope: kAudioDevicePropertyScopeInput) == device
        else { exit(4) }
        event(2)
    }

    static func verify(_ unit: AudioUnit?) {
        var device = AudioDeviceID(0)
        var bytes: UInt32 = 4
        guard let unit,
            AudioUnitGetProperty(
                unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global,
                0, &device, &bytes) == noErr
        else { exit(3) }
        checkDevice(device)
    }

    @MainActor static func run(_ app: AppController) async {
        let env = ProcessInfo.processInfo.environment
        precondition(env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["VIRTUAL_RUNNER"] == "yes")
        precondition(env["LIGHTTTS_TEST_AUDIO"] == nil && env["LIGHTTTS_TEST_WAV"] == nil)
        precondition(env["LIGHTTTS_TEST_MODEL"] == "uninstalled")
        let defaults = UserDefaults.standard
        precondition(defaults.string(forKey: "soundEffects") == "Off")
        precondition(defaults.string(forKey: "recordingSound") == "None")
        precondition(!defaults.bool(forKey: "increaseMicVolume"))
        precondition((defaults.string(forKey: "inputDeviceUID") ?? "").isEmpty)
        precondition(AVCaptureDevice.authorizationStatus(for: .audio) == .authorized)
        let history = app.history.count
        let clipboard = NSPasteboard.general.changeCount
        try! await Task.sleep(nanoseconds: 2_000_000_000)
        event(1)
        app.start()
        for _ in 0..<400 {
            if app.state == "recording" { break }
            try! await Task.sleep(nanoseconds: 10_000_000)
        }
        precondition(app.state == "recording" && app.recordingPanelVisible)
        event(3)
        try! await Task.sleep(nanoseconds: 60_000_000_000)
        event(4)
        precondition(app.state == "recording" && app.recordingPanelVisible)
        app.cancel()
        precondition(app.state == "idle")
        event(6)
        try! await Task.sleep(nanoseconds: 4_000_000_000)
        precondition(app.state == "idle" && !app.recordingPanelVisible)
        precondition(app.history.count == history && NSPasteboard.general.changeCount == clipboard)
        event(7)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
