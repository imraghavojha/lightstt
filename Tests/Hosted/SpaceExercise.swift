// Compiled into the disposable hosted test app only.
import AppKit
import ApplicationServices

@MainActor enum SpaceExercise {
    static var changes = 0
    static func mark(_ stage: Int) {
        print("LAB spaces.stage", stage)
        fflush(stdout)
    }

    static func check(_ good: Bool, line: Int = #line) {
        if !good {
            print("LAB spaces.fault", line)
            fflush(stdout)
            exit(2)
        }
    }
    static func pause(_ ms: UInt64) async {
        try! await Task.sleep(nanoseconds: ms * 1_000_000)
    }
    static func eventually(_ line: Int = #line, _ condition: () -> Bool) async {
        for _ in 0..<500 {
            if condition() { return }
            await pause(20)
        }
        check(false, line: line)
    }

    static func run(_ app: AppController) async {
        let env = ProcessInfo.processInfo.environment
        check(env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["GITHUB_ACTIONS"] == "true")
        check(env["LIGHTTTS_TEST_AUDIO"] != nil && env["LIGHTTTS_TEST_MODEL"] == "uninstalled")
        let dir = URL(fileURLWithPath: env["SPACE_TEMP"]!)
        let receiver = pid_t(env["RECEIVER"]!)!
        func active() -> Bool {
            let current = NSWorkspace.shared.frontmostApplication
            return current?.processIdentifier == receiver
                && current?.bundleIdentifier == "test.lighttts.spaces"
        }
        func key(_ code: CGKeyCode, _ pressed: Bool) {
            check(active())
            if env["SPACE_MODE"] == "direct" {
                app.fixturePress(code, pressed)
                return
            }
            let common = env["SPACE_MODE"] == "common"
            let translated: CGKeyCode = common ? (code == 106 ? 53 : 49) : code
            let event = CGEvent(
                keyboardEventSource: CGEventSource(stateID: .hidSystemState),
                virtualKey: translated, keyDown: pressed)!
            event.flags =
                common
                ? (code == 106
                    ? [] : (code == 64 ? [.maskAlternate, .maskShift] : [.maskAlternate]))
                : [.maskSecondaryFn]
            event.post(tap: .cghidEventTap)
        }
        func press(_ code: CGKeyCode) async {
            key(code, true)
            await pause(30)
            key(code, false)
        }
        func toggle(_ name: String, _ next: String, visible: Bool) async {
            let initial = changes
            try! Data().write(to: dir.appendingPathComponent(name))
            await eventually {
                FileManager.default.fileExists(
                    atPath: dir.appendingPathComponent("ready-" + next).path)
            }
            await eventually { changes > initial && active() }
            await pause(350)
            check(app.recordingPanelVisible == visible)
            if visible {
                check(app.state == "recording")
                await eventually { app.visibleInActiveSpace }
            } else {
                check(app.state == "idle" && !app.visibleInActiveSpace)
            }
        }

        mark(1)
        check(AXIsProcessTrusted() && CGPreflightPostEventAccess())
        await eventually { active() }
        await RecordingHUDView.checkPresentation(island: false)
        await RecordingHUDView.checkPresentation(island: true)
        check(active())
        check(app.installTestShortcuts())
        let observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil, queue: .main
        ) { _ in MainActor.assumeIsolated { changes += 1 } }
        mark(2)
        for i in 0..<12 {
            print("LAB spaces.press", i)
            fflush(stdout)
            await press(79)
            await eventually { app.state == "recording" && app.recordingPanelVisible }
            await press(106)
            await eventually { app.state == "idle" && !app.recordingPanelVisible }
        }
        mark(3)
        // Drop just the notification for a physical release. Independently
        // check the event source while the key is held and after key-up.
        if env["SPACE_MODE"] != "direct" {
            HotkeyMonitor.suppressRelease = 2
            key(64, true)
            await eventually { app.state == "recording" }
            await pause(900)
            let witness = app.probePhysicalKey()
            let listening = CGPreflightListenEventAccess()
            check(app.state == "recording")
            key(64, false)
            await eventually { HotkeyMonitor.lost == 1 }
            let off = !app.probePhysicalKey()
            print("LAB spaces.held", witness ? 1 : 0)
            print("LAB spaces.up", off ? 1 : 0)
            print("LAB spaces.trusted", listening ? 1 : 0)
            fflush(stdout)
            await pause(1900)
            print("LAB spaces.stuck", app.state == "recording" ? 1 : 0)
            fflush(stdout)
            check(witness && off && app.state == "error" && app.message.contains("silent"))
            app.cancel()
            await eventually { app.state == "idle" && !app.recordingPanelVisible }
            // With a missing toggle-up, the next press must stop this take
            // instead of being swallowed as an auto-repeat.
            HotkeyMonitor.suppressRelease = 1
            key(79, true)
            await eventually { app.state == "recording" }
            await pause(550)
            key(79, false)
            await eventually { HotkeyMonitor.lost == 2 }
            await pause(850)
            check(app.state == "recording")
            await press(79)
            await eventually { app.state != "recording" }
            check(app.state == "error" && app.message.contains("silent"))
            app.cancel()
            await eventually { app.state == "idle" && !app.recordingPanelVisible }
            print("LAB spaces.recovered", HotkeyMonitor.lost)
        }
        key(64, true)
        await eventually { app.state == "recording" }
        await press(106)
        await eventually { app.state == "idle" }
        await press(79)
        await eventually { app.state == "recording" && app.visibleInActiveSpace }
        key(64, false)
        await pause(400)
        check(app.state == "recording" && app.visibleInActiveSpace)
        mark(4)
        await toggle("enter", "leave", visible: true)
        mark(5)
        await press(106)
        await eventually { app.state == "idle" && !app.recordingPanelVisible }
        await toggle("leave", "return", visible: false)
        mark(6)
        await press(79)
        await eventually { app.state == "recording" && app.visibleInActiveSpace }
        await toggle("return", "back", visible: true)
        await toggle("back", "end", visible: true)
        await press(106)
        await eventually { app.state == "idle" && !app.recordingPanelVisible }
        check(app.history.isEmpty)
        NSWorkspace.shared.notificationCenter.removeObserver(observer)
        print("LAB spaces.changes", changes)
        mark(7)
        try! Data().write(to: dir.appendingPathComponent("end"))
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}
