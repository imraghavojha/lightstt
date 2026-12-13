import AppKit
import Foundation

func report(_ label: String, _ values: [Int]) {
    print("LAB player." + label, values)
    fflush(stdout)
}

#if LOCAL_SENDER
    final class Receiver {
        let enabled: Bool
        init(enabled: Bool) { self.enabled = enabled }
        @discardableResult func command(_ key: Character) -> [Int] {
            var values = [UInt8](repeating: 0, count: 5)
            if enabled { commandLocalPlayer(key.asciiValue!, &values) }
            return values.map(Int.init)
        }
    }
#else
    final class Receiver {
        let process = Process()
        let input = Pipe()
        let output = Pipe()
        init(_ path: String) throws {
            process.executableURL = URL(fileURLWithPath: path)
            process.standardInput = input
            process.standardOutput = output
            process.standardError = FileHandle.nullDevice
            try process.run()
            _ = status()
        }
        func status() -> [Int] {
            let bytes = output.fileHandleForReading.readData(ofLength: 5)
            guard bytes.count == 5 else { exit(35) }
            return bytes.map(Int.init)
        }
        @discardableResult func command(_ key: Character) -> [Int] {
            input.fileHandleForWriting.write(Data([key.asciiValue!]))
            return status()
        }
        func quit() {
            try? input.fileHandleForWriting.close()
            process.waitUntilExit()
        }
    }

#endif
#if LOCAL_PORT
    // Local descriptor round trips never invoke event.sendEvent or the system
    // Automation service. System authorization has its own, separate live job.
    // The test hook runs on the serialized player queue, just after
    // validating the identity of the process the command would address.
    enum AddressLookup {
        static var interrupt: ((String, PlayerIntentTracker, String) -> Void)?
    }
    struct LocalPort: PlayerEventTransport {
        func authorized(_ identifier: String) -> Bool { identifier == Bundle.main.bundleIdentifier }
        func exchange(_ event: NSAppleEventDescriptor) -> NSAppleEventDescriptor? {
            decodeLocalEvent(event)
        }
    }
#endif

@main
enum Observe {
    static func run() throws -> Int32 {
        #if LOCAL_SENDER
            let first = Receiver(enabled: true)
            let second = Receiver(enabled: false)
            let processes = 1
        #else
            let processes = 2
            let first = try Receiver(CommandLine.arguments[1])
            defer { first.quit() }
            let second = try Receiver(CommandLine.arguments[2])
            defer { second.quit() }
        #endif
        #if LOCAL_PORT
            let controller = SystemPlayerController(transport: LocalPort())
        #else
            let controller = SystemPlayerController()
        #endif
        let gate = MediaGate()
        let player = PlayerMediaController(players: controller, gate: gate) {
            Thread.sleep(forTimeInterval: 0.05)
        }
        let session = MediaPauseSession(controller: player)
        var targets = controller.runningPlayers().sorted()
        for _ in 0..<30 where targets.count < processes {
            Thread.sleep(forTimeInterval: 0.05)
            targets = controller.runningPlayers().sorted()
        }
        #if !LOCAL_SENDER
            for (receiver, identifier) in [
                (first, "test.lighttts.solo"), (second, "test.lighttts.ensemble"),
            ] {
                let app = NSRunningApplication(
                    processIdentifier: receiver.process.processIdentifier)
                let running = NSRunningApplication.runningApplications(
                    withBundleIdentifier: identifier)
                let pid = receiver.process.processIdentifier
                let byName = NSAppleEventDescriptor(bundleIdentifier: identifier)
                let byPid = NSAppleEventDescriptor(processIdentifier: pid)
                let statuses = [byName, byPid].map { target in
                    Int(
                        AEDeterminePermissionToAutomateTarget(
                            target.aeDesc, typeWildCard, typeWildCard, false))
                }
                report("preflight", statuses)
                let matched = running.filter { $0.processIdentifier == pid }
                report(
                    "registration",
                    [
                        running.count, matched.count, app != nil ? 1 : 0,
                        app?.bundleIdentifier == identifier ? 1 : 0,
                        app?.launchDate != nil ? 1 : 0, app?.isFinishedLaunching == true ? 1 : 0,
                    ])
            }
        #endif
        report("registered", [targets.count])
        guard targets.count == processes else { return 41 }
        let authorization = targets.map { controller.authorized($0) ? 1 : 0 }
        report("authorized", authorization)
        guard authorization == [Int](repeating: 1, count: processes) else { return 42 }
        var errors = 0
        for code: Character in [
            "a", "d", "p", "u", "t", "s", "r", "e", "i", "j", "n", "v", "z", "m", "k", "b", "c",
            "w", "o", "h", "g", "y", "x", "a",
        ] {
            var paused = 0
            var resumed = 0
            var unconfirmed = 0
            player.onObservedPause = { paused += 1 }
            player.onObservedResume = { resumed += 1 }
            player.onUnconfirmedResume = { unconfirmed += 1 }
            let name = String(code)
            let mode: Character = ["u", "t", "s"].contains(code) ? "a" : code
            first.command(code == "v" || code == "z" ? "n" : mode)
            second.command(code == "a" ? "a" : "p")
            Thread.sleep(forTimeInterval: 0.08)
            gate.setOperation(gate.start())
            var failed = false
            do { try session.begin() } catch { failed = true }
            let active = first.command("?")
            let other = second.command("?")
            if ["u", "t", "s", "v", "z"].contains(code) { first.command(code == "z" ? "t" : code) }
            Thread.sleep(forTimeInterval: 0.12)
            gate.setOperation(gate.stop())
            session.end()
            session.end()
            let end = first.command("?")
            let otherEnd = second.command("?")
            let expectedFailure = code == "e" || code == "i"
            let userStopped = code == "h" || code == "g"
            let changed = !expectedFailure && !["p", "o", "h"].contains(code)
            let shouldResume =
                changed
                && !["u", "t", "s", "v", "z", "m", "k", "b", "c", "w", "g", "y", "x"].contains(code)
            let paired = code == "a" ? processes - 1 : 0
            let requested = shouldResume ? 1 : 0
            let restored = shouldResume && code != "j" ? 1 : 0
            var ok = failed == expectedFailure && paused == (changed ? 1 : 0) + paired
            ok = ok && resumed == restored + paired && unconfirmed == (code == "j" ? 1 : 0)
            ok = ok && active[0] == (code == "h" ? 2 : expectedFailure ? 1 : 0) && active[2] == 0
            ok = ok && active[1] == ((changed || code == "i") ? 1 : 0)
            ok = ok && end[2] == requested && end[4] == 0
            ok =
                ok
                && end[0]
                    == (code == "s" || userStopped
                        ? 2 : expectedFailure || code == "y" ? 1 : restored)
            ok = ok && other[0] == 0 && other[1] == paired && other[2] == 0
            ok = ok && otherEnd[0] == paired && otherEnd[2] == paired && otherEnd[4] == 0
            let counts = [ok ? 1 : 0, failed ? 1 : 0, paused, resumed, unconfirmed]
            report(name, counts + active + end + other + otherEnd)
            if !ok { errors += 1 }
        }
        // The first Stop is still queued when the next Start arrives.
        // Simulate a Play between takes, then a manual pause during
        // track lookup. The player sends no notifications on either edge.
        for replacement in [false, true] {
            first.command("n")
            second.command("p")
            gate.setOperation(gate.start())
            try session.begin()
            let held = first.command("?")
            let stopped = gate.stop()
            let next = gate.start()
            gate.setOperation(stopped)
            session.end()
            let deferred = first.command("?")
            first.command("o")
            if replacement { first.command("v") }
            gate.setOperation(next)
            try session.begin()
            let user = first.command("?")
            gate.setOperation(gate.stop())
            session.end()
            session.end()
            let end = first.command("?")
            let ok =
                held[0] == 0 && held[1] == 1 && deferred[2] == 0
                && user[0] == 0 && user[1] == 0 && end[0] == 0
                && end[1] == 0 && end[2] == 0 && end[4] == 0
            report("handoff", [ok ? 1 : 0, replacement ? 1 : 0] + held + deferred + user + end)
            if !ok { errors += 1 }
        }
        #if LOCAL_PORT
            for trial in 0..<5 {
                first.command("n")
                let control = MediaGate()
                let driver = IndependentPlayers(running: AutomationPlayers.runningBundles) {
                    bundle in
                    let app = SystemPlayerController(transport: LocalPort(), only: bundle)
                    return PlayerMediaController(players: app, gate: control)
                }
                let direct = MediaPauseSession(controller: driver)
                var next: Int?
                var interrupted = 0
                AddressLookup.interrupt = { command, intent, bundle in
                    guard command == ["Paus", "Play", "Play", "Give", "Hold"][trial] else { return }
                    interrupted += 1
                    AddressLookup.interrupt = nil
                    switch trial {
                    case 0: control.stop()
                    case 1: next = control.start()
                    default:
                        // The user plays and then pauses again on the same track.
                        first.command("u")
                        intent.playbackChanged(bundle: bundle, state: "playing")
                        intent.playbackChanged(bundle: bundle, state: "paused")
                    }
                }
                control.setOperation(control.start())
                try? direct.begin()
                if trial != 0 { control.setOperation(control.stop()) }
                direct.end()
                let interim = first.command("?")
                if let next {
                    control.setOperation(next)
                    try direct.begin()
                    control.setOperation(control.stop())
                    direct.end()
                }
                direct.end()
                let final = first.command("?")
                let expected = trial == 0 ? [1, 0, 0] : trial == 4 ? [0, 0, 0] : [0, 1, 0]
                let restored = trial == 1 ? [1, 1, 1] : expected
                let ok =
                    interrupted == 1 && interim.prefix(3).elementsEqual(expected)
                    && final.prefix(3).elementsEqual(restored) && final[4] == 0
                report("address", [trial, interrupted, ok ? 1 : 0] + interim + final)
                if !ok { errors += 1 }
                AddressLookup.interrupt = nil
            }
        #endif
        return errors == 0 ? 0 : 43
    }
    static func main() {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.accessory)
        #if LOCAL_SENDER
            prepareLocalPlayer()
        #endif
        DispatchQueue.global(qos: .userInitiated).async {
            do { exit(try run()) } catch { exit(40) }
        }
        NSApp.run()
    }
}
