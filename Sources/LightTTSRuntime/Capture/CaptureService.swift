import Foundation

public enum CaptureServiceError: Error, Equatable {
    case alreadyRecording
    case routeUnavailable
    case awaitingInputStream
}

@MainActor
public final class CaptureService: CaptureServicing {
    private let factory: any CaptureDriverFactory
    private var driver: (any CaptureDriver)?
    // The driver may keep its reply or call it twice. The completion may
    // own the delivered recording, which in turn owns its driver. Release
    // the completion here on cancel, restart or the first valid reply.
    private struct Drain {
        let driver: any CaptureDriver
        let completion: @MainActor (CapturedAudio?) -> Void
    }
    private var draining: Drain?
    private var deviceUID = ""
    private var generation: UInt64 = 0

    private let sampleTime: @Sendable () -> TimeInterval
    private var activity: InputActivity?
    var health: InputHealth? { activity?.snapshot }
    var progressRequired = false {
        didSet { activity?.setProgressRequired(progressRequired) }
    }

    public init(
        factory: any CaptureDriverFactory,
        sampleTime: @escaping @Sendable () -> TimeInterval = {
            ProcessInfo.processInfo.systemUptime
        }
    ) {
        self.factory = factory
        self.sampleTime = sampleTime
    }

    public func start(
        deviceUID: String, onLevel: @escaping @MainActor @Sendable (Float) -> Void
    ) throws {
        guard driver == nil else { throw CaptureServiceError.alreadyRecording }
        draining = nil
        generation &+= 1
        let currentGeneration = generation
        let newDriver = factory.makeDriver()
        driver = newDriver
        self.deviceUID = deviceUID
        do {
            try newDriver.start(deviceUID: deviceUID) { [weak self] level in
                Task { @MainActor [weak self] in
                    guard let self, self.driver != nil, self.generation == currentGeneration else {
                        return
                    }
                    onLevel(level)
                }
            }
        } catch {
            driver = nil
            generation &+= 1
            _ = newDriver.stop()
            throw error
        }
    }

    func onInputReady(_ uid: String, _ ready: @escaping @MainActor () -> Void) -> (
        any ScheduledCancellation
    )? {
        factory.onInputReady(uid, ready)
    }

    func seal() { driver?.seal() }

    public func stop() -> CapturedAudio? {
        guard let driver else { return nil }
        activity = nil
        self.driver = nil
        generation &+= 1
        return CapturedAudio(pcm: driver.stop(), deviceUID: deviceUID, driver: driver)
    }

    /// Relinquish the live driver immediately. A stale or repeated completion
    /// can never consume a newer take or keep the driver alive after cancel.
    public func finish(_ completion: @escaping @MainActor (CapturedAudio?) -> Void) {
        guard let driver else {
            completion(nil)
            return
        }
        activity = nil
        self.driver = nil
        generation &+= 1
        let token = generation
        draining = Drain(driver: driver, completion: completion)
        driver.finish { [weak self] pcm in
            guard let self, self.generation == token, let finished = self.draining else { return }
            self.draining = nil
            finished.completion(
                CapturedAudio(pcm: pcm, deviceUID: self.deviceUID, driver: finished.driver))
        }
    }

    public func cancel() {
        draining = nil
        guard let driver else { return }
        activity = nil
        self.driver = nil
        generation &+= 1
        driver.finish { _ in }
    }
}

extension CaptureService {
    public func open(
        deviceUID: String, retrying: Bool = false,
        onLevel: @escaping @MainActor @Sendable (Float) -> Void,
        disconnected: @escaping @MainActor @Sendable () -> Void
    ) async throws -> InputRoute {
        guard driver == nil else { throw CaptureServiceError.alreadyRecording }
        draining = nil
        let fresh = retrying ? factory.makeRetryDriver() : factory.makeDriver()
        guard let next = fresh as? any RoutedCaptureDriver else {
            throw CaptureServiceError.routeUnavailable
        }
        generation &+= 1
        let token = generation
        let monitor = InputActivity(now: sampleTime, requireProgress: progressRequired)
        activity = monitor
        driver = next
        self.deviceUID = deviceUID
        do {
            let route = try await next.open(
                deviceUID: deviceUID,
                onLevel: { [weak self] level in
                    guard monitor.offer(level) else { return }
                    Task { @MainActor in
                        guard self?.generation == token, let latest = monitor.drain() else {
                            return
                        }
                        onLevel(latest)
                    }
                },
                disconnected: { [weak self] in
                    Task { @MainActor in
                        guard self?.generation == token else { return }
                        disconnected()
                    }
                })
            guard generation == token else { throw CancellationError() }
            monitor.opened()
            return route
        } catch {
            if generation == token { cancel() }
            throw error
        }
    }
}
