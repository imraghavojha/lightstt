import Foundation

@MainActor private final class SimulatedDriver: RoutedCaptureDriver {
    var level: (@Sendable (Float) -> Void)?
    var disconnect: (@Sendable () -> Void)?
    var cancelDuringOpen: (() -> Void)?
    var stopCount = 0
    var device: UInt32 = 0
    var pcm: [Float] = []

    func start(deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void) throws {
        level = onLevel
    }
    func open(
        deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void,
        disconnected: @escaping @Sendable () -> Void
    ) async throws -> InputRoute {
        disconnect = disconnected
        try start(deviceUID: deviceUID, onLevel: onLevel)
        cancelDuringOpen?()
        guard InputHealth.verified(expected: UInt32(deviceUID) ?? 1, actual: device) else {
            throw CaptureServiceError.routeUnavailable
        }
        return InputRoute(device: device, name: "fixture")
    }
    func stop() -> PCM16k {
        stopCount += 1
        return PCM16k(samples: pcm)
    }
}

@MainActor private final class SimulatedDevices: CaptureDriverFactory {
    var next = SimulatedDriver()
    func makeDriver() -> any CaptureDriver { next }
}

@MainActor private final class SimulatedEngine: EngineClient, EngineClientFactory {
    var crash: (@MainActor @Sendable () -> Void)?
    var loads = 0
    var stopped = 0
    var fail = false
    var expected = [Float]()

    func load(
        _ configuration: EngineConfiguration, onCrash: @escaping @MainActor @Sendable () -> Void
    ) async throws -> any EngineClient {
        crash = onCrash
        loads += 1
        return self
    }
    func transcribe(_ audio: PCM16k) async throws -> String {
        precondition(audio.samples == expected, "changed or truncated PCM")
        if fail { throw CocoaError(.fileReadUnknown) }
        return "complete"
    }
    func terminate() { stopped += 1 }
}

@MainActor func exerciseBoundaries(seed: Int, scheduler: any RuntimeScheduling) async throws {
    let devices = SimulatedDevices()
    let capture = CaptureService(factory: devices)
    let first = devices.next
    let cancelled = seed.isMultiple(of: 2)
    if cancelled {
        first.device = 1
        first.cancelDuringOpen = { capture.cancel() }
    }
    do {
        _ = try await capture.open(
            deviceUID: "", onLevel: { _ in fatalError("late meter") },
            disconnected: { fatalError("late disconnect") })
        fatalError("bad startup accepted")
    } catch is CancellationError {
        precondition(cancelled)
    } catch CaptureServiceError.routeUnavailable {
        precondition(!cancelled)
    }
    first.cancelDuringOpen = nil
    precondition(first.stopCount == 1)
    let next = SimulatedDriver()
    devices.next = next
    next.device = UInt32(seed % 7 + 1)
    next.pcm = [0, Float(seed % 12001) / 12000, -0.75, 0]
    var disconnects = 0
    let route = try await capture.open(
        deviceUID: String(next.device), onLevel: { _ in }, disconnected: { disconnects += 1 })
    precondition(route.device == next.device)
    first.level?(1)
    first.disconnect?()
    next.disconnect?()
    // Use an actor queue barrier to let the enqueued callbacks run.
    await withCheckedContinuation { continuation in
        Task { @MainActor in continuation.resume() }
    }
    precondition(disconnects == 1)
    let audio = capture.stop()!
    precondition(audio.deviceUID == String(next.device) && next.stopCount == 1)
    precondition(audio.pcm.samples == next.pcm && capture.stop() == nil)
    let engine = SimulatedEngine()
    engine.expected = next.pcm
    let service = TranscriptionService(factory: engine, scheduler: scheduler)
    let config = EngineConfiguration(modelID: "fixture", language: "en")
    engine.fail = true
    do {
        _ = try await service.transcribe(audio.pcm, using: config, purpose: .live)
        fatalError("helper failure hidden")
    } catch is CocoaError {}
    let staleCrash = engine.crash
    engine.fail = false
    let text = try await service.transcribe(audio.pcm, using: config, purpose: .live)
    staleCrash?()
    precondition(service.snapshot.loaded == config && text == "complete")
    let again = try await service.transcribe(
        audio.pcm, using: config, purpose: .history(entryID: UUID()))
    precondition(again == text && engine.loads == 2)
    service.shutdown()
    precondition(engine.stopped == 2 && service.snapshot.loaded == nil)
}
