import LightTTSRuntime

@MainActor
final class NativeCaptureDriverFactory: CaptureDriverFactory {
    func makeDriver() -> any CaptureDriver {
        NativeCaptureDriver()
    }
}

@MainActor
private final class NativeCaptureDriver: RoutedCaptureDriver {
    private var capture: AudioCapture?

    func start(deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void) throws {
        let capture = AudioCapture(onLevel: onLevel)
        try capture.start(deviceUID: deviceUID)
        self.capture = capture
    }

    func open(
        deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void,
        disconnected: @escaping @Sendable () -> Void
    ) async throws -> InputRoute {
        let capture = AudioCapture(onLevel: onLevel)
        self.capture = capture
        return try await capture.open(deviceUID: deviceUID, disconnected: disconnected)
    }

    var interrupted: Bool { capture?.interrupted == true }

    func finish(_ completion: @escaping @MainActor @Sendable (PCM16k) -> Void) {
        guard let capture else {
            completion(PCM16k(samples: []))
            return
        }
        capture.finish { completion(PCM16k(samples: $0)) }
    }

    func seal() { capture?.seal() }

    func stop() -> PCM16k {
        PCM16k(samples: capture?.stop() ?? [])
    }
}

@MainActor
final class NativeInputDevicesProvider: InputDevicesProviding {
    func devices() async -> [InputDeviceDescriptor] {
        InputDevice.available.map { InputDeviceDescriptor(id: $0.id, name: $0.name) }
    }
}
