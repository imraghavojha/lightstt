// Appended to MenuBarController only in a disposable release checkout.
extension MenuBarController {
    func exercise() async {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        precondition(ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] != nil)
        func stage(_ name: String) {
            print("PATH \(name)")
            fflush(stdout)
        }
        func settle(_ ms: UInt64 = 450) async {
            try! await Task.sleep(nanoseconds: ms * 1_000_000)
        }
        func click(_ title: String) {
            menuNeedsUpdate(menu)
            stage("step-menu-built")
            guard let index = menu.items.firstIndex(where: { item in
                let displayed = item.attributedTitle?.string ?? item.title
                return displayed.split(separator: "\t").first.map(String.init) == title
            }) else { preconditionFailure("missing menu item") }
            stage("step-found")
            precondition(menu.item(at: index)?.isEnabled == true)
            menu.performActionForItem(at: index)
            stage("step-clicked")
        }
        func record() {
            let before = DispatchTime.now().uptimeNanoseconds
            app.handleShortcut(true)
            app.handleShortcut(false)
            precondition(app.state == "recording" && app.recordingPanelVisible)
            precondition(app.recordingPanelJoinsSpaces && app.recordingPanelTransparent)
            let elapsed = DispatchTime.now().uptimeNanoseconds - before
            stage("record-\(elapsed)")
        }
        await settle()
        stage("ready")
        await settle(80)
        record()
        await settle()
        stage("active")
        await settle(80)
        app.cancel()
        await settle()
        precondition(!app.recordingPanelVisible && app.state == "idle")
        stage("after-cancel")
        for _ in 0..<12 {
            await settle(95)
            record()
            await settle(120)
            app.cancel()
        }
        await settle()
        stage("after-repeats")
        await settle(100)
        stage("step-start")
        click("Start Recording")
        await settle(180)
        precondition(app.recordingPanelVisible && app.state == "recording")
        NSWorkspace.shared.notificationCenter.post(
            name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        precondition(app.recordingPanelVisible && app.state == "recording")
        stage("step-cancel")
        click("Cancel Recording")
        await settle()
        precondition(app.state == "idle" && !app.recordingPanelVisible)
        NSWorkspace.shared.notificationCenter.post(
            name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        precondition(!app.recordingPanelVisible)
        stage("menu")
        await settle(80)
        _ = malloc_zone_pressure_relief(nil, 0)
        await settle(250)
        stage("menu-trim")
        for n in 0..<3 {
            await settle(100)
            click("Settings…")
            await settle(800)
            guard let visible = window, visible.isVisible, visible.contentView != nil else {
                preconditionFailure("missing settings window")
            }
            stage("settings-\(n)")
            await settle(90)
            visible.performClose(nil)
            await settle(650)
            precondition(window?.isVisible != true)
            stage("closed-\(n)")
        }
        await settle(500)
        precondition(app.state == "idle")
        stage("end")
        await settle(80)
        _ = malloc_zone_pressure_relief(nil, 0)
        await settle(250)
        stage("settings-trim")
        await settle(200)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
