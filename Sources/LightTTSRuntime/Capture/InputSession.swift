import Foundation

/// Owns one choice from shortcut down to stop. Only retry before advertising a verified
/// route. A mid-take route change must never splice two microphones into one recording.
@MainActor
public final class InputSession {
    public enum Failure: Equatable {
        case denied, unavailable, disconnected, stalled
    }

    public enum Event {
        case opened(InputRoute)
        case signal(InputHealth.Signal)
        case level(Float)
        case failure(Failure)
    }

    private let service: CaptureService
    private let scheduler: any RuntimeScheduling
    private let diagnostics: Diagnostics
    private var observe: (@MainActor (Event) -> Void)?
    private var watch: (any ScheduledCancellation)?
    private var work: Task<Void, Never>?
    private var epoch: UInt64 = 0
    private var health: InputHealth?
    public private(set) var route: InputRoute?
    public var signal: InputHealth.Signal? { route == nil ? nil : health?.signal }

    public init(
        factory: any CaptureDriverFactory, scheduler: any RuntimeScheduling,
        diagnostics: Diagnostics = .shared
    ) {
        service = CaptureService(factory: factory)
        self.scheduler = scheduler
        self.diagnostics = diagnostics
    }

    public func start(
        deviceUID: String,
        permission: @escaping @MainActor () async -> Bool,
        observe: @escaping @MainActor (Event) -> Void
    ) {
        cancel()
        self.observe = observe
        let token = epoch
        work = Task { [weak self] in
            guard !Task.isCancelled else { return }
            let granted = await permission()
            guard let self, self.epoch == token else { return }
            guard granted else {
                self.fail(.denied)
                return
            }
            self.diagnostics.record(deviceUID.isEmpty ? .followingDefault : .pinned)
            await self.open(deviceUID, token: token, attempt: 0)
        }
    }

    private func open(_ uid: String, token: UInt64, attempt: Int) async {
        guard epoch == token else { return }
        health = InputHealth(now: scheduler.monotonicTime)
        do {
            let active = try await service.open(
                deviceUID: uid,
                onLevel: { [weak self] level in self?.receive(level) },
                disconnected: { [weak self] in self?.fail(.disconnected) })
            guard epoch == token else { return }
            route = active
            work = nil
            diagnostics.record(.routeVerified)
            // Input can arrive before open returns. Keep any real sample
            // observations, but do not present them until route readback succeeded.
            if health?.signal == .waiting { health = InputHealth(now: scheduler.monotonicTime) }
            observe?(.opened(active))
            guard epoch == token else { return }
            publishSignal()
            armWatch(token)
        } catch {
            guard epoch == token else { return }
            health = nil
            // Bluetooth can briefly expose an output-only route as the headset changes profile.
            guard attempt < 2 else {
                fail(.unavailable)
                return
            }
            diagnostics.record(.routeRetry)
            watch = scheduler.schedule(after: attempt == 0 ? 0.12 : 0.35) { [weak self] in
                guard let self, self.epoch == token else { return }
                self.work = Task { [weak self] in
                    await self?.open(uid, token: token, attempt: attempt + 1)
                }
            }
        }
    }

    private func receive(_ level: Float) {
        guard level.isFinite else { return }
        let previous = health?.signal
        health?.receive(level: level, now: scheduler.monotonicTime)
        guard route != nil else { return }
        if health?.signal != previous { publishSignal() }
        observe?(.level(level))
    }

    private func publishSignal() {
        guard let signal = health?.signal else { return }
        switch signal {
        case .waiting: diagnostics.record(.waiting)
        case .receiving: diagnostics.record(.receiving)
        case .silent: diagnostics.record(.silent)
        }
        observe?(.signal(signal))
    }

    // One deadline, no work on idle and no timer reset per audio buffer.
    private func armWatch(_ token: UInt64) {
        guard epoch == token, let health else { return }
        let remaining = health.timeUntilStall(now: scheduler.monotonicTime)
        guard remaining > 0 else {
            fail(.stalled)
            return
        }
        watch = scheduler.schedule(after: remaining) { [weak self] in self?.armWatch(token) }
    }

    private func fail(_ failure: Failure) {
        guard let handler = observe else { return }
        switch failure {
        case .denied: diagnostics.record(.permissionDenied)
        case .unavailable: diagnostics.record(.routeFailed)
        case .disconnected: diagnostics.record(.disconnected)
        case .stalled: diagnostics.record(.inputStalled)
        }
        let token = epoch
        observe = nil
        handler(.failure(failure))
        if token == epoch { cancel() }
    }

    public func startFile(
        deviceUID: String, onLevel: @escaping @MainActor @Sendable (Float) -> Void
    ) throws {
        diagnostics.record(.fileInput)
        try service.start(deviceUID: deviceUID, onLevel: onLevel)
    }

    private func invalidate() {
        epoch &+= 1
        watch?.cancel()
        watch = nil
        work?.cancel()
        work = nil
        observe = nil
        route = nil
        health = nil
    }

    public func finish(_ completion: @escaping @MainActor (CapturedAudio?) -> Void) {
        invalidate()
        service.finish(completion)
    }

    public func seal() { service.seal() }

    public func stop() -> CapturedAudio? {
        invalidate()
        return service.stop()
    }

    public func cancel() {
        invalidate()
        service.cancel()
    }
}
