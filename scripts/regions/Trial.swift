import Darwin

@_silgen_name("regions") func regions(_ stage: Int32)

extension MenuBarController {
    @MainActor
    func memoryTrial() async {
        let env = ProcessInfo.processInfo.environment
        precondition(
            env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["LIGHTTTS_TEST_AUDIO"] != nil)
        precondition(UserDefaults.standard.string(forKey: "soundEffects") == "Off")
        func pause(_ ms: Int) async { try! await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000) }
        func settle() {
            guard let w = window, w.isVisible, let c = w.contentView else { preconditionFailure() }
            c.layoutSubtreeIfNeeded()
            w.displayIfNeeded()
            CATransaction.flush()
        }
        await pause(300)
        regions(5)
        let how = env["REGION_MODE"]!
        if how == "status" || how == "full" {
            menuNeedsUpdate(menu)
            await pause(150)
        }
        regions(6)
        for i in 0..<3 {
            app.start()
            precondition(app.state == "recording" && app.recordingPanelVisible)
            await pause(300)
            regions(Int32(7 + i * 2))
            app.cancel()
            precondition(app.state == "idle" && !app.recordingPanelVisible)
            await pause(350)
            regions(Int32(8 + i * 2))
        }
        if how == "full" {
            app.recordings.install(
                (0..<500).map {
                    HistoryEntry(
                        text: "Sample " + String($0),
                        date: Date(timeIntervalSince1970: 1_750_000_000 - Double($0) * 8640))
                })
        }
        regions(13)
        for (i, page) in ["Sound", "Configuration", "Models", "Library"].enumerated() {
            app.selectSettings(page)
            if i == 0 { openSettingsWindow() }
            await pause(530)
            settle()
            regions(Int32(14 + i))
        }
        window!.performClose(nil)
        await pause(800)
        precondition(window?.isVisible != true)
        regions(18)
        if how == "full" { precondition(app.history.count == 500) }
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
