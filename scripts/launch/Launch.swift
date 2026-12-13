import Foundation
import AppKit

enum LaunchFixture {
    static var file: String {
        let args = CommandLine.arguments
        return args[args.firstIndex(of: "--result")! + 1]
    }
    static func setup() {
        precondition(CommandLine.arguments.contains("--ui-fixture"))
        precondition(setenv("LIGHTTTS_TEST_AUDIO", file + ".wav", 1) == 0)
        precondition(setenv("LIGHTTTS_TEST_MODEL", "uninstalled", 1) == 0)
        let env = ProcessInfo.processInfo.environment
        precondition(env["LIGHTTTS_TEST_AUDIO"] == file + ".wav")
        precondition(env["LIGHTTTS_TEST_MODEL"] == "uninstalled")
    }
}
extension MenuBarController {
    @MainActor func launchExercise() async {
        let result = FileHandle(forWritingAtPath: LaunchFixture.file)!
        defer { try? result.close() }
        let env = ProcessInfo.processInfo.environment
        let marker = env["LIGHTTTS_SENTINEL"] == "present" ? 1 : 0
        var compact = 0
        if env["MallocSpaceEfficient"] == "1" { compact = 1 }
        if env["MallocNanoZone"] != nil { compact += 2 }
        if env["MallocMaxMagazines"] == "1" { compact += 4 }
        if env["MallocLargeCache"] == "0" { compact += 8 }
        if env["MallocNanoZone"] == "1" { compact += 16 }
        let zone = Int(probe_zone())
        let defaults = UserDefaults.standard
        precondition(defaults.string(forKey: "soundEffects") == "Off")
        precondition(defaults.string(forKey: "recordingSound") == "None")
        precondition(!defaults.bool(forKey: "increaseMicVolume"))
        func pause(_ ms: UInt64) async { try! await Task.sleep(nanoseconds: ms * 1_000_000) }
        func tick() -> UInt64 { DispatchTime.now().uptimeNanoseconds }
        func measure(_ index: Int, _ duration: UInt64 = 0) async {
            let pid = ProcessInfo.processInfo.processIdentifier
            let values = [Int(pid), marker, compact, index, Int(duration), zone]
            try! result.write(contentsOf: JSONEncoder().encode(values) + Data([10]))
            await pause(140)
        }
        precondition(status.button?.image != nil && !app.recordingPanelVisible)
        await measure(0)
        await pause(250)
        await measure(1)
        let initial = app.history.count
        for i in 0..<6 {
            let began = tick()
            app.start()
            let shown = tick() - began
            precondition(app.recordingPanelVisible && app.state == "recording")
            await pause(260)
            app.cancel()
            precondition(
                app.state == "idle" && !app.recordingPanelVisible && app.history.count == initial)
            await pause(165)
            await measure(i + 2, shown)
        }
        let now = tick()
        menuNeedsUpdate(menu)
        let cost = tick() - now
        precondition(menu.items.count >= 5)
        await measure(8, cost)
        for (i, page) in ["Configuration", "Library", "Sound", "Models", "Configuration"]
            .enumerated()
        {
            app.selectSettings(page)
            let began = tick()
            openSettingsWindow()
            let elapsed = tick() - began
            let visible = NSApp.windows.filter { $0.title == "LightTTS" && $0.isVisible }
            precondition(visible.count == 1)
            let window = visible.first
            precondition(window?.isVisible == true)
            await pause(360)
            precondition(app.settingsSelection == page)
            window?.close()
            await pause(275)
            precondition(window?.isVisible != true && !app.recordingPanelVisible)
            await measure(i + 9, elapsed)
        }
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}

@_silgen_name("probe_zone") private func probe_zone() -> Int32
