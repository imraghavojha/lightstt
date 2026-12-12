import Darwin

@_silgen_name("regions") func regions(_ stage: Int32)
@_silgen_name("trim") func trim() -> UInt64

extension MenuBarController {
    @MainActor
    func trial() async {
        let env = ProcessInfo.processInfo.environment
        precondition(
            env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["LIGHTTTS_TEST_AUDIO"] != nil)
        precondition(UserDefaults.standard.string(forKey: "soundEffects") == "Off")
        func pause(_ ms: Int) async { try! await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000) }
        let how = env["STRATEGY"]!
        var stage: Int32 = 0
        func stamp() {
            regions(stage)
            stage += 1
        }
        func relieve() async {
            let flush = how == "trim" || how == "both"
            let t = DispatchTime.now().uptimeNanoseconds
            let bytes = await Task.detached(priority: .utility) { flush ? trim() : 0 }.value
            let dt = DispatchTime.now().uptimeNanoseconds - t
            print("LAB trim", [dt, bytes])
            fflush(stdout)
        }
        await pause(450)
        stamp()
        menuNeedsUpdate(menu)
        precondition(menu.numberOfItems > 0)
        for i in 0..<5 {
            app.start()
            precondition(app.state == "recording" && app.recordingPanelVisible)
            await pause(120)
            app.cancel()
            precondition(app.state == "idle" && !app.recordingPanelVisible)
            await pause(i == 4 ? 550 : 130)
        }
        stamp()
        await relieve()
        await pause(450)
        stamp()
        app.recordings.install(
            (0..<500).map {
                HistoryEntry(
                    text: "Sample " + String($0),
                    date: Date(timeIntervalSince1970: 1_750_000_000 - Double($0) * 8640))
            })
        let selections = ["Sound", "Configuration", "Models", "Library"]
        for cycle in 0..<12 {
            for (i, page) in selections.enumerated() {
                let start = DispatchTime.now().uptimeNanoseconds
                app.selectSettings(page)
                if i == 0 { openSettingsWindow() }
                guard let w = window, w.isVisible, let c = w.contentView else {
                    preconditionFailure()
                }
                c.layoutSubtreeIfNeeded()
                w.displayIfNeeded()
                CATransaction.flush()
                let dt = DispatchTime.now().uptimeNanoseconds - start
                print("LAB present", [UInt64(cycle), UInt64(i), dt])
                fflush(stdout)
                await pause(275)
                precondition(app.settingsSelection == page && w.isVisible && settingsHost === c)
            }
            stamp()
            window!.performClose(nil)
            await pause(185)
            precondition(window?.isVisible != true)
            if how == "drop" || how == "both" {
                window = nil
                settingsHost = nil
            }
            await pause(270)
            stamp()
            await relieve()
            await pause(285)
            stamp()
            precondition(app.history.count == 500)
        }
        await pause(1500)
        stamp()
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
