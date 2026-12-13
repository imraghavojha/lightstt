import LightTTSRuntime
import Combine

@MainActor
final class NativeCaptureDriverFactory: CaptureDriverFactory {
    func makeDriver() -> any CaptureDriver {
        NativeCaptureDriver(preferDirect: true)
    }

    func makeRetryDriver() -> any CaptureDriver {
        NativeCaptureDriver(preferDirect: false)
    }

    func onInputReady(_ uid: String, _ ready: @escaping @MainActor () -> Void) -> (
        any ScheduledCancellation
    )? {
        ProfileSubscription(uid: uid, ready: ready)
    }

    private final class ProfileSubscription: ScheduledCancellation {
        private var updates: AnyCancellable?
        init(uid: String, ready: @escaping @MainActor () -> Void) {
            // Inventory can still contain the previous profile. Only a
            // subsequent publication may bring an attempt forward.
            updates = InputCatalogue.shared.$inventory.dropFirst().filter {
                $0.choices(for: "").contains { $0.id == uid }
            }.first().sink { _ in
                Task { @MainActor in ready() }
            }
        }
        func cancel() {
            updates?.cancel()
            updates = nil
        }
    }
}

@MainActor
private final class NativeCaptureDriver: RoutedCaptureDriver {
    private var capture: AudioCapture?
    #if LIGHTTTS_EXERCISE
        deinit { FixtureOwnership.shared.dropped() }
    #endif
    private let preferDirect: Bool

    init(preferDirect: Bool) { self.preferDirect = preferDirect }

    func start(deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void) throws {
        let capture = AudioCapture(onLevel: onLevel)
        try capture.start(deviceUID: deviceUID)
        self.capture = capture
    }

    func open(
        deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void,
        disconnected: @escaping @Sendable () -> Void
    ) async throws -> InputRoute {
        let capture = AudioCapture(
            inventory: InputCatalogue.shared.inventory, preferDirect: preferDirect, onLevel: onLevel
        )
        self.capture = capture
        return try await capture.open(deviceUID: deviceUID, disconnected: disconnected)
    }

    var interrupted: Bool { capture?.interrupted == true }
    var timingGap: InputClock.Interval { capture?.timingGap ?? .none }

    func finish(_ completion: @escaping @MainActor @Sendable (PCM16k) -> Void) {
        guard let capture else {
            completion(PCM16k(samples: []))
            return
        }
        capture.finish(completion)
    }

    func seal() { capture?.seal() }

    func stop() -> PCM16k {
        capture?.stop() ?? PCM16k(samples: [])
    }
}
