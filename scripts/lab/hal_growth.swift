import AppKit
import AVFoundation
import Foundation
import LightTTSRuntime

@_silgen_name("growth_snapshot") private func snapshot()

/// One fresh process per study. A recording must have a verified route and
/// actual silent PCM. Count only completed drains, including after cancel.
final class RouteCensus: @unchecked Sendable {
    static let shared = RouteCensus()
    private let lock = NSLock()
    private var direct = 0
    private var unit = 0
    private var drained = 0
    private var failures = 0
    private var frames = 0

    var counters: [Int] { lock.withLock { [direct, unit, drained, failures, frames] } }
    var finished: Int { lock.withLock { drained } }

    func opened(_ source: HALInput, _ expected: AudioDeviceID) {
        let raw = source.directClient
        let ok = source.device == expected && source.healthy
        lock.withLock {
            if raw { direct += 1 } else { unit += 1 }
            if !ok { failures += 1 }
        }
    }

    func ended(_ pcm: PCM16k, failed: Bool) {
        let silence = !pcm.isEmpty && pcm.withSamples { $0.allSatisfy { $0 == 0 } }
        lock.withLock {
            drained += 1
            frames += pcm.count
            if !silence || failed { failures += 1 }
        }
    }
}

@MainActor enum HALGrowth {
    static func pause(_ ms: UInt64) async {
        try! await Task.sleep(nanoseconds: ms * 1_000_000)
    }

    static func require(_ ok: Bool, _ line: Int = #line) {
        if !ok {
            print("PHASEFAULT", line)
            fflush(stdout)
            exit(1)
        }
    }

    static func wait(_ ok: @MainActor () -> Bool) async {
        for _ in 0..<500 {
            if ok() { return }
            await pause(4)
        }
        require(ok())
    }

    static func report(_ p: Int, _ n: Int) async {
        await pause(650)
        let census = RouteCensus.shared.counters
        print("CENSUS", census.map(String.init).joined(separator: " "))
        print("PHASE", p, n, census[2])
        snapshot()
        fflush(stdout)
        if [0, 500, 1000].contains(n) {
            for _ in 0..<1200 {
                if FileManager.default.fileExists(atPath: "sampled") { break }
                await pause(50)
            }
            try! FileManager.default.removeItem(atPath: "sampled")
        }
    }

    static func capture(_ uid: String, direct: Bool) async {
        let levels = AsyncStream<Float>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let capture = AudioCapture(preferDirect: direct) { value in
            levels.continuation.yield(value)
        }
        do {
            let route = try await capture.open(deviceUID: uid) { levels.continuation.finish() }
            require(InputDevice.uid(of: route.device) == uid)
            var iterator = levels.stream.makeAsyncIterator()
            let first = await iterator.next()
            require(first == 0)
            levels.continuation.finish()
            await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
                capture.finish { pcm in
                    require(!pcm.isEmpty && !capture.interrupted)
                    c.resume()
                }
            }
        } catch { require(false) }
    }

    static func run(_ app: AppController, _ menu: MenuBarController) async {
        let env = ProcessInfo.processInfo.environment
        require(env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["VIRTUAL_RUNNER"] == "yes")
        require(env["LIGHTTTS_TEST_AUDIO"] == nil && env["LIGHTTTS_TEST_WAV"] == nil)
        require(env["LIGHTTTS_TEST_MODEL"] == "uninstalled")
        require(AVCaptureDevice.authorizationStatus(for: .audio) == .authorized)
        let prefs = UserDefaults.standard
        require(prefs.string(forKey: "soundEffects") == "Off")
        require(prefs.string(forKey: "recordingSound") == "None")
        require(!prefs.bool(forKey: "increaseMicVolume"))
        guard let pin = InputDevice.systemDefault?.id, !pin.isEmpty else {
            require(false)
            return
        }
        await pause(1000)
        let kept = app.history.map(\.id)
        let board = NSPasteboard.general.changeCount
        // Keep the original direct / AUHAL / full-app experiment separate.
        // In the longer run, alternate a fixed pin with 1,000 changes
        // between the same pin and the system default, all through the app.
        let extended = env["HAL_EXTENDED"] == "1"
        let phases = extended ? (4..<10) : (0..<4)
        for p in phases {
            if extended { InputSelection.current = pin }
            await report(p, 0)
            let before = RouteCensus.shared.finished
            for n in 1...1000 {
                switch p {
                case 0:
                    require(InputDevice.available.contains { $0.id == pin })
                    require(InputDevice.systemDefault?.id == pin)
                    await Task.yield()
                case 1, 2:
                    await capture(pin, direct: p == 1)
                case 3...9:
                    if !p.isMultiple(of: 2) {
                        InputSelection.current = n.isMultiple(of: 2) ? pin : ""
                    }
                    app.start()
                    await wait { app.inputObserved == .silent }
                    require(app.state == "recording" && app.recordingPanelVisible)
                    require(app.routeObserved.flatMap { InputDevice.uid(of: $0) } == pin)
                    app.cancel()
                    await wait { RouteCensus.shared.finished == before + n }
                    require(app.state == "idle" && !app.recordingPanelVisible)
                default: require(false)
                }
                if n.isMultiple(of: 100) { await report(p, n) }
            }
            require(app.history.map(\.id) == kept && NSPasteboard.general.changeCount == board)
        }
        if extended {
            // Record a final settled checkpoint. No new requests or writes.
            await pause(30_000)
            await report(10, 0)
        }
        menu.endProbe()
    }
}
