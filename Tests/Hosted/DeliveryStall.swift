import AppKit
import Foundation
import LightTTSRuntime

/// Delay just the reply from focus capture. Real controller, worker, history,
/// pasteboard and cancellation paths. Never issues a paste into another app.
@MainActor
enum DeliveryStall {
    private typealias Probe = HostedInteraction
    private static var waiting = [CheckedContinuation<FocusResult, Never>]()
    private(set) static var armed = false

    static func ticket() -> FocusTicket {
        FocusTicket(receipt: ClipboardSession.shared.receipt()) {
            await withCheckedContinuation { waiting.append($0) }
        }
    }

    private static func release() {
        waiting.removeFirst().resume(returning: FocusResult(target: nil, disposition: .unavailable))
    }

    static func run(_ app: AppController) async {
        let env = ProcessInfo.processInfo.environment
        let expected = try! JSONDecoder().decode(
            [String: String].self, from: Data(contentsOf: URL(fileURLWithPath: env["EXPECTED"]!)))
        let text = expected[Probe.primary]!
        Probe.require(!text.isEmpty && UserDefaults.standard.bool(forKey: "autoPaste"))
        Probe.require(UserDefaults.standard.bool(forKey: "keepModelLoaded"))
        Probe.require(app.state == "idle" && app.history.isEmpty)
        let count = NSPasteboard.general.changeCount
        armed = true
        var warm = true
        var released = true
        func begin(_ i: Int) async {
            let previous = waiting.count
            app.start()
            await Probe.wait {
                app.state == "recording" && Probe.ended == i
            }
            app.stop()
            await Probe.wait(100) { waiting.count == previous + 1 }
            Probe.require(app.state == "processing" && Probe.writes == i)
            Probe.require(app.exerciseLoaded == Probe.primary)
            Probe.step("before-" + String(i))
            await Probe.delay(150)
            if previous > 0 {
                // A previous operation finally replies while its replacement waits.
                release()
                await Probe.delay(150)
                Probe.require(app.state == "processing" && waiting.count == 1)
                Probe.require(NSPasteboard.general.changeCount == count)
            }
        }
        for i in 1...3 {
            await begin(i)
            app.cancel()
            Probe.require(app.state == "idle" && app.history.isEmpty)
            await Probe.delay(500)
            if app.exerciseLoaded != Probe.primary { warm = false }
            Probe.require(NSPasteboard.general.changeCount == count)
            if !FixtureOwnership.shared.observed(i) { released = false }
            Probe.step("cancel-" + String(i))
            await Probe.delay(150)
        }
        await begin(4)
        let limit = ProcessInfo.processInfo.systemUptime + 10
        while app.state == "processing" && ProcessInfo.processInfo.systemUptime < limit {
            await Probe.delay(25)
        }
        Probe.step("timeout")
        Probe.require(app.state == "error" && app.message.contains("Library"))
        Probe.require(app.history.count == 1 && app.history[0].text == text)
        Probe.require(NSPasteboard.general.changeCount == count)
        Probe.require(app.exerciseLoaded == Probe.primary && warm)
        let first = app.history[0].id
        app.cancel()
        await begin(5)
        Probe.require(app.history.count == 1 && app.history[0].id == first)
        release()
        await Probe.wait { app.state == "idle" || app.state == "error" }
        Probe.require(waiting.isEmpty && app.state == "idle")
        Probe.require(NSPasteboard.general.string(forType: .string) == text)
        Probe.require(
            app.history.count == 2 && app.history[0].text == text && app.history[1].id == first)
        Probe.require(app.exerciseLoaded == Probe.primary)
        await Probe.wait { app.history.allSatisfy { app.historyAudioURL($0) != nil } }
        Probe.require(FixtureOwnership.shared.observed(5) && released)
        Probe.step("copied")
        await Probe.delay(200)
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
}

/// Track release itself, not an attempt to cancel or dequeue an operation.
final class FixtureOwnership: @unchecked Sendable {
    static let shared = FixtureOwnership()
    private let lock = NSLock()
    private var drivers = 0
    private var released = 0
    private var live = 0
    func mapped() { lock.withLock { live += 1 } }
    func unmapped() {
        lock.withLock {
            live -= 1
            released += 1
        }
    }
    func dropped() { lock.withLock { drivers += 1 } }
    func observed(_ i: Int) -> Bool {
        let values = lock.withLock { [drivers, released, live] }
        print("LEASE", i, values[0], values[1], values[2])
        fflush(stdout)
        return values == [i, i, 0]
    }
}
