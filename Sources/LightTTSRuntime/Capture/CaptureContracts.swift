import Foundation

public struct PCM16k: Equatable, Sendable {
    public static let sampleRate = 16_000
    public let samples: [Float]
    public init(samples: [Float]) {
        self.samples = samples
    }
}

/// Retains the stopped driver until processing has finished.
@MainActor
public final class CapturedAudio {
    public let pcm: PCM16k
    public let deviceUID: String
    public let driver: any CaptureDriver
    public let interrupted: Bool
    public init(pcm: PCM16k, deviceUID: String, driver: any CaptureDriver) {
        self.pcm = pcm
        self.deviceUID = deviceUID
        self.driver = driver
        self.interrupted = driver.interrupted
    }
}

@MainActor
public protocol CaptureServicing: AnyObject {
    func start(deviceUID: String, onLevel: @escaping @MainActor @Sendable (Float) -> Void) throws
    func stop() -> CapturedAudio?
    func cancel()
}

@MainActor
public protocol CaptureDriver: AnyObject {
    func start(deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void) throws
    /// Close the input gate synchronously. A later finish drains accepted frames.
    func seal()
    func stop() -> PCM16k
    /// Seal input synchronously. Drain work may complete on a later main-actor turn.
    func finish(_ completion: @escaping @MainActor @Sendable (PCM16k) -> Void)
    var interrupted: Bool { get }
}

extension CaptureDriver {
    public func finish(_ completion: @escaping @MainActor @Sendable (PCM16k) -> Void) {
        completion(stop())
    }

    public var interrupted: Bool { false }
    public func seal() {}
}

@MainActor
public protocol CaptureDriverFactory {
    func makeDriver() -> any CaptureDriver
}

@MainActor
public protocol RoutedCaptureDriver: CaptureDriver {
    func open(
        deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void,
        disconnected: @escaping @Sendable () -> Void
    ) async throws -> InputRoute
}

public struct InputRoute: Sendable {
    public let device: UInt32
    public let name: String
    public init(device: UInt32, name: String) {
        self.device = device
        self.name = name
    }
}
