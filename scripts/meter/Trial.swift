import QuartzCore

@MainActor enum Trial {
    static let mode = ProcessInfo.processInfo.environment["TRIAL"]!
    static let pixels: CGFloat = 0.0625
    static let reuse = mode.hasPrefix("cache") || mode.hasPrefix("shared")
    static let current = mode.hasPrefix("explicit") || mode.hasPrefix("cache")
    static let settled = mode.hasPrefix("settled") || mode.hasPrefix("together")
    static let nested = !mode.hasPrefix("direct") && !mode.hasPrefix("together")
    static let island = mode.hasSuffix("-island")
    static let linear = CAMediaTimingFunction(name: .linear)
    static var received = 0
    static var rendered = 0
    static var exact: CGFloat = 0
    static var maximum: CGFloat = 0
    static var total: CGFloat = 0
    static func observe(_ next: CGFloat, _ actual: CGFloat, _ scale: CGFloat) {
        if next != exact { exact = next > exact ? next : exact * 0.6 + next * 0.4 }
        let error = abs(exact - actual) * 7 * scale
        maximum = max(maximum, error)
        total += error
        received += 1
        if received.isMultiple(of: 60) { event() }
    }
    static func event() {
        print("LAB meter", [received, rendered, Int(maximum * 1000000), Int(total * 1000000)])
        fflush(stdout)
    }
}

extension MenuBarController {
    @MainActor func meterTest() async {
        let env = ProcessInfo.processInfo.environment
        precondition(
            env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["LIGHTTTS_TEST_AUDIO"] != nil)
        precondition(UserDefaults.standard.string(forKey: "soundEffects") == "Off")
        func pause(_ ms: UInt64) async { try! await Task.sleep(nanoseconds: ms * 1_000_000) }
        await pause(320)
        await RecordingHUDView.probe()
        await pause(160)
        Trial.event()
        app.start()
        precondition(app.recordingPanelVisible && app.state == "recording")
        for _ in 0..<280 {
            if Trial.received == 240 { break }
            await pause(100)
        }
        precondition(Trial.received == 240 && app.state == "recording")
        precondition(Trial.maximum <= Trial.pixels + 0.001)
        await pause(100)
        app.cancel()
        await pause(250)
        precondition(!app.recordingPanelVisible && app.state == "idle" && Trial.received == 240)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
