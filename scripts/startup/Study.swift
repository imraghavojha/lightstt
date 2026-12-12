import CoreAudio
import LightTTSRuntime

enum Boot {
    static let mode: String = ProcessInfo.processInfo.environment["LIGHTTTS_BOOT"]!
    static let pool = mode == "pool" || mode == "both"
}

extension MenuBarController {
    @MainActor func study() async {
        let env = ProcessInfo.processInfo.environment
        precondition(
            env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["GITHUB_ACTIONS"] == "true")
        precondition(
            env["LIGHTTTS_TEST_AUDIO"] == nil && env["LIGHTTTS_TEST_MODEL"] == "uninstalled")
        precondition(
            AVCaptureDevice.authorizationStatus(for: .audio) == .authorized && AXIsProcessTrusted())
        let prefs = UserDefaults.standard
        precondition(
            prefs.string(forKey: "soundEffects") == "Off"
                && prefs.string(forKey: "recordingSound") == "None")
        precondition(!prefs.bool(forKey: "increaseMicVolume") && InputSelection.current.isEmpty)
        let original = InputDevice.systemDefault?.id
        precondition(original != nil)
        func pause(_ ms: UInt64) async { try! await Task.sleep(nanoseconds: ms * 1_000_000) }
        func event(_ n: Int, _ duration: UInt64 = 0, _ open: UInt64 = 0) {
            print("LAB boot", [n, Int(duration), Int(open)])
            fflush(stdout)
        }
        func now() -> UInt64 { DispatchTime.now().uptimeNanoseconds }
        await pause(320)
        precondition(status.button?.image != nil && !app.recordingPanelVisible)
        event(0)
        await pause(120)
        for i in 1...6 {
            let began = now()
            app.start()
            let shown = now()
            precondition(app.recordingPanelVisible)
            for _ in 0..<400 {
                if app.inputStatus?.contains("Silent samples") == true { break }
                await pause(5)
            }
            let first = now()
            precondition(app.inputStatus?.contains("Silent samples") == true)
            precondition(app.state == "recording" && app.recordingPanelVisible)
            event(i * 2 - 1, shown - began, first - began)
            await pause(240)
            precondition(InputDevice.systemDefault?.id == original)
            let cancel = now()
            app.cancel()
            let hidden = now()
            precondition(app.state == "idle" && !app.recordingPanelVisible)
            await pause(250)
            event(i * 2, hidden - cancel)
            await pause(70)
        }
        let a = now()
        menuNeedsUpdate(menu)
        let b = now()
        precondition(menu.items.count >= 5 && !app.recordingPanelVisible)
        await pause(380)
        event(13, b - a)
        await pause(165)
        let when = now()
        app.settingsSelection = "Configuration"
        openSettingsWindow()
        precondition(window?.isVisible == true)
        event(14,now()-when)
        await pause(500)
        window?.close()
        await pause(500)
        precondition(window?.isVisible != true)
        event(15)
        await pause(120)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
