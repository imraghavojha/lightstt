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
    private var ready: (any ScheduledCancellation)?
    private var received = false
    private var retry: UInt64 = 0
    private var watch: (any ScheduledCancellation)?
    private var work: Task<Void, Never>?
    private var epoch: UInt64 = 0
    public var progressRequired: Bool {
        get { service.progressRequired }
        set { service.progressRequired = newValue }
    }
    public private(set) var route: InputRoute?
    public private(set) var signal: InputHealth.Signal?

    public init(
        factory: any CaptureDriverFactory, scheduler: any InputScheduling,
        diagnostics: Diagnostics = .shared
    ) {
        service = CaptureService(factory: factory, sampleTime: scheduler.sampleTime)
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
        if deviceUID.isEmpty {
            diagnostics.trace(.requestedRoute, value: .count(0))
        } else {
            diagnostics.identify(.requestedRoute, .init(deviceUID))
        }
        diagnostics.trace(.permissionQuery)
        work = Task { [weak self] in
            guard !Task.isCancelled else { return }
            let granted = await permission()
            guard let self, self.epoch == token else { return }
            guard granted else {
                self.fail(.denied)
                return
            }
            self.diagnostics.trace(.permissionGranted)
            self.diagnostics.record(deviceUID.isEmpty ? .followingDefault : .pinned)
            await self.open(deviceUID, token: token, attempt: 0)
        }
    }

    private func open(_ uid: String, token: UInt64, attempt: Int) async {
        guard epoch == token else { return }
        do {
            diagnostics.trace(.captureOpenRequested, value: .count(attempt + 1))
            let active = try await service.open(
                deviceUID: uid, retrying: attempt > 0,
                onLevel: { [weak self] level in self?.receive(level) },
                disconnected: { [weak self] in self?.fail(.disconnected) })
            guard epoch == token else { return }
            route = active
            work = nil
            if attempt > 0 { diagnostics.trace(.routeRecovered, value: .count(attempt)) }
            diagnostics.record(.routeVerified)
            // Input can arrive before open returns. Keep any real sample
            // observations, but do not present them until route readback succeeded.
            signal = service.health?.signal
            observe?(.opened(active))
            guard epoch == token else { return }
            publishSignal()
            armWatch(token)
        } catch {
            guard epoch == token else { return }
            signal = nil
            // A connected headset may publish the input side of a new
            // profile later than the device itself. Only a verified, live
            // pin with no stream qualifies for the additional wait.
            let attached = !uid.isEmpty && error as? CaptureServiceError == .awaitingInputStream
            let delay: TimeInterval
            switch attempt {
            case 0: delay = 0.12
            case 1: delay = 0.35
            case 2 where attached: delay = 1.5
            default:
                fail(.unavailable)
                return
            }
            diagnostics.record(.routeRetry)
            retry &+= 1
            let ticket = retry
            let resume: @MainActor () -> Void = { [weak self] in
                guard let self, self.epoch == token, self.retry == ticket else { return }
                self.retry &+= 1
                self.watch?.cancel()
                self.watch = nil
                self.ready?.cancel()
                self.ready = nil
                self.work = Task { [weak self] in
                    await self?.open(uid, token: token, attempt: attempt + 1)
                }
            }
            watch = scheduler.schedule(after: delay, resume)
            if attached { ready = service.onInputReady(uid, resume) }
        }
    }

    private func receive(_ level: Float) {
        guard route != nil, let current = service.health?.signal else { return }
        if signal != current {
            let take = epoch
            if signal == .waiting, current != .waiting {
                watch?.cancel()
                armWatch(take)
                guard epoch == take else { return }
            }
            signal = current
            publishSignal()
            // An observer may cancel and reopen a different input synchronously.
            guard epoch == take else { return }
        }
        observe?(.level(level))
    }

    private func publishSignal() {
        guard let signal else { return }
        if !received, signal != .waiting {
            received = true
            diagnostics.trace(.samplesArrived)
        }
        switch signal {
        case .waiting: diagnostics.record(.waiting)
        case .receiving: diagnostics.record(.receiving)
        case .silent: diagnostics.record(.silent)
        }
        observe?(.signal(signal))
    }

    // One deadline, no work on idle and no timer reset per audio buffer.
    private func armWatch(_ token: UInt64) {
        guard epoch == token, let health = service.health else { return }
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
        ready?.cancel()
        ready = nil
        watch?.cancel()
        watch = nil
        work?.cancel()
        work = nil
        observe = nil
        route = nil
        signal = nil
        received = false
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
        if observe != nil && route == nil { diagnostics.trace(.openingAbandoned) }
        invalidate()
        service.cancel()
    }
}
