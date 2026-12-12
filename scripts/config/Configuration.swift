import Darwin

@MainActor enum Timing {
    static var warm = false
    static let variant = ProcessInfo.processInfo.environment["STUDY"]!
    static var permissions: UInt64 = 0
    static var login: UInt64 = 0
    static var bodies = [Int](repeating: 0, count: 4)
    static func clear() {
        permissions = 0
        login = 0
        bodies = [Int](repeating: 0, count: 4)
    }
    static func record(_ index: Int) { bodies[index] += 1 }
}

extension MenuBarController {
    @MainActor func study() async {
        let env = ProcessInfo.processInfo.environment
        precondition(
            env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["LIGHTTTS_TEST_AUDIO"] != nil)
        func pause(_ ms: Int) async { try! await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000) }
        func now() -> UInt64 { DispatchTime.now().uptimeNanoseconds }
        await pause(320)
        app.selectSettings("Sound")
        openSettingsWindow()
        await pause(430)
        guard let window, window.isVisible, let body = window.contentView else {
            preconditionFailure()
        }
        func draw() {
            body.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
            CATransaction.flush()
        }
        draw()
        for index in 0..<7 {
            Timing.clear()
            let t = now()
            app.selectSettings("Configuration")
            let d = now()
            draw()
            let end = now()
            await pause(290)
            precondition(app.settingsSelection == "Configuration" && window.isVisible)
            let before = now()
            draw()
            let end2 = now()
            precondition(__LOGINCONFIRMED__)
            let metrics =
                [
                    index, Int(d - t), Int(end - d), Int(end2 - before), Int(Timing.login),
                    Int(Timing.permissions),
                ] + Timing.bodies
            print("LAB page", metrics)
            fflush(stdout)
            app.selectSettings("Sound")
            draw()
            await pause(166)
        }
        window.performClose(nil)
        await pause(440)
        print("LAB page", [99])
        fflush(stdout)
        await pause(160)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
