import Darwin
extension MenuBarController {
    @MainActor
    func renderingTrial() async {
        let env = ProcessInfo.processInfo.environment
        precondition(
            env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["LIGHTTTS_TEST_AUDIO"] != nil)
        precondition(UserDefaults.standard.string(forKey: "soundEffects") == "Off")
        func pause(_ ms: Int) async { try! await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000) }
        func stage(_ n: Int, _ elapsed: Int = 0) {
            var stats = malloc_statistics_t()
            malloc_zone_statistics(nil, &stats)
            print(
                "LAB event",
                [
                    n, elapsed, Trial.body, Trial.header, Trial.groups, Int(stats.blocks_in_use),
                    Int(stats.size_in_use), Int(stats.size_allocated),
                ])
            fflush(stdout)
        }
        func settle() {
            guard let w = window, w.isVisible, let c = w.contentView else { preconditionFailure() }
            c.layoutSubtreeIfNeeded()
            w.displayIfNeeded()
            CATransaction.flush()
        }
        func show(_ id: Int) {
            let t = DispatchTime.now().uptimeNanoseconds
            openSettingsWindow()
            settle()
            stage(id, Int((DispatchTime.now().uptimeNanoseconds - t) / 1000))
        }
        func animate(_ id: Int) async {
            stage(id)
            for _ in 0..<6 {
                app.start()
                precondition(app.state == "recording" && app.recordingPanelVisible)
                app.trialSignal("Waiting for samples")
                await pause(65)
                for j in 0..<6 {
                    app.trialSignal(j % 2 == 0 ? "Receiving audio" : "Silent samples")
                    await pause(65)
                }
                app.cancel()
                precondition(app.state == "idle" && !app.recordingPanelVisible)
                await pause(65)
            }
            await pause(90)
            stage(id + 1)
        }
        await pause(400)
        stage(0)
        await animate(1)
        menuNeedsUpdate(menu)
        await pause(300)
        stage(3)
        app.recordings.install(
            (0..<500).map {
                HistoryEntry(
                    text: "Synthetic entry " + String($0),
                    date: Date(timeIntervalSince1970: 1_750_000_000 - Double($0) * 8640))
            })
        app.selectSettings("Sound")
        show(4)
        await pause(350)
        stage(5)
        await animate(6)
        app.selectSettings("Configuration")
        await pause(500)
        settle()
        await animate(8)
        app.selectSettings("Models")
        await pause(700)
        settle()
        await animate(10)
        app.selectSettings("Library")
        await pause(700)
        settle()
        await animate(12)
        window!.performClose(nil)
        await pause(450)
        precondition(window?.isVisible != true)
        stage(14)
        for i in 0..<10 {
            app.selectSettings(["Sound", "Configuration", "Library", "Models"][i % 4])
            show(20 + i * 2)
            await pause(300)
            settle()
            window!.performClose(nil)
            await pause(230)
            precondition(window?.isVisible != true)
            stage(21 + i * 2)
        }
        await pause(900)
        stage(40)
        await pause(120)
        _ = malloc_zone_pressure_relief(nil, 0)
        await pause(250)
        stage(41)
        precondition(app.history.count == 500)
        await pause(100)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
@MainActor enum Trial {
    static var body = 0, header = 0, groups = 0
    static let mode = ProcessInfo.processInfo.environment["RENDER_MODE"]!
}
