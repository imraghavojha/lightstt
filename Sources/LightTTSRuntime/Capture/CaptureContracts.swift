import Foundation

/// Retains the stopped driver until processing has finished.
@MainActor
public final class CapturedAudio {
    public let pcm: PCM16k
    public let deviceUID: String
    public let driver: any CaptureDriver
    public let interrupted: Bool
    /// Both clocks advanced without matching frames. A timing gap does not
    /// tell us which sounds, if any, were missing from the input.
    public let timingGap: InputClock.Interval
    public init(pcm: PCM16k, deviceUID: String, driver: any CaptureDriver) {
        self.pcm = pcm
        self.deviceUID = deviceUID
        self.driver = driver
        self.interrupted = driver.interrupted
        timingGap = driver.timingGap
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
    var timingGap: InputClock.Interval { get }
}

extension CaptureDriver {
    public func finish(_ completion: @escaping @MainActor @Sendable (PCM16k) -> Void) {
        completion(stop())
    }

    public var interrupted: Bool { false }
    public var timingGap: InputClock.Interval { .none }
    public func seal() {}
}

@MainActor
public protocol CaptureDriverFactory {
    func makeDriver() -> any CaptureDriver
    /// A new driver, optionally using a more compatible setup after a failed open.
    func makeRetryDriver() -> any CaptureDriver
    /// Optional one-shot hint for an attached pin that has no input stream yet.
    /// The next open still has to verify the hardware.
    func onInputReady(_ uid: String, _ ready: @escaping @MainActor () -> Void) -> (
        any ScheduledCancellation
    )?
}

extension CaptureDriverFactory {
    public func makeRetryDriver() -> any CaptureDriver { makeDriver() }

    public func onInputReady(_ uid: String, _ ready: @escaping @MainActor () -> Void) -> (
        any ScheduledCancellation
    )? { nil }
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
    public let identity: RouteIdentity?

    public init(identity: RouteIdentity, name: String) {
        self.identity = identity
        self.device = identity.device
        self.name = name
    }

    // A simulated input has no authority to control a physical mixer.
    public init(device: UInt32, name: String) {
        self.identity = nil
        self.device = device
        self.name = name
    }
}
