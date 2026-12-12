import Foundation

/// No microphone is opened. Both the selected object and the externally
/// observed object are inputs to the production route verifier.
@MainActor
final class InputPort: RoutedCaptureDriver {
    let take: Take
    let available: Bool
    var sample: (@Sendable (Float) -> Void)?
    var disconnect: (@Sendable () -> Void)?
    private var drained: (@MainActor @Sendable (PCM16k) -> Void)?
    private(set) var sealed = false
    var timingGap: InputClock.Interval {
        guard sealed else { return .none }
        return InputClock.Interval(rawValue: take.lengthTicks % 4)!
    }
    private(set) var finishes = 0
    init(_ take: Take, available: Bool) {
        self.take = take
        self.available = available
    }
    func start(deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void) throws {
        preconditionFailure("unexpected file capture")
    }
    func open(
        deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void,
        disconnected: @escaping @Sendable () -> Void
    ) async throws -> InputRoute {
        Check.require(deviceUID == take.selection, "selection changed during retry")
        sample = onLevel
        disconnect = disconnected
        let selected = RouteIdentity(selection: deviceUID, device: take.id, uid: take.uid)!
        let wrong = take.fault == .wrongRoute
        let matches = selected.matches(
            active: take.id, uid: wrong && take.pin ? "different" : take.uid,
            alive: true, hasInput: available, systemDefault: !take.pin && !wrong ? take.id : 99)
        guard matches else { throw CaptureServiceError.routeUnavailable }
        return InputRoute(device: take.id, name: "fixture")
    }
    func seal() { sealed = true }
    func finish(_ completion: @escaping @MainActor @Sendable (PCM16k) -> Void) {
        seal()
        finishes += 1
        drained = completion
    }
    func stop() -> PCM16k { preconditionFailure("blocking drain") }
    func deliver() {
        drained?(PCM16k(samples: take.audio))
    }
    func replay() {
        disconnect?()
        sample?(1)
        deliver()
    }
}
@MainActor
final class Devices: CaptureDriverFactory {
    var take: Take!
    var attempts = 0
    var current: InputPort?
    var total = 0
    func makeDriver() -> any CaptureDriver {
        attempts += 1
        total += 1
        let driver = InputPort(take, available: attempts > take.settling)
        current = driver
        return driver
    }
}

// Native-only descriptors and tracing. StoppedTake and HistoryEntry
// themselves are the same sources compiled into the application.
enum ModelSession {
    struct Request {
        struct Model { let name: String }
        let model: Model
        let configuration: EngineConfiguration
    }
}
enum LaunchTrace { static func mark(_ stage: String) {} }

@MainActor
final class Engines: EngineClientFactory {
    final class Client: EngineClient {
        unowned let factory: Engines
        let config: EngineConfiguration
        let crash: @MainActor @Sendable () -> Void
        var terminated = false
        init(
            factory: Engines, configuration: EngineConfiguration,
            crash: @escaping @MainActor @Sendable () -> Void
        ) {
            self.factory = factory
            config = configuration
            self.crash = crash
        }
        func transcribe(_ audio: PCM16k) async throws -> String {
            Check.require(!terminated, "used a dead helper")
            let plan = factory.take!
            Check.require(plan.configuration == config, "model changed under stopped take")
            Check.require(audio.samples == plan.audio, "lost, altered or spliced audio")
            factory.inferences += 1
            factory.inFlight?()
            if plan.fault == .brokenHelper {
                crash()
                throw SpeechError.audio("fixture failure")
            }
            return plan.phrase
        }
        func terminate() {
            Check.require(!terminated, "terminated twice")
            terminated = true
            factory.exits += 1
            factory.lateCrash = crash
        }
    }
    var take: Take!
    var loads = 0
    var exits = 0
    var inferences = 0
    var inFlight: (() -> Void)?
    var loading: (() -> Void)?
    var lateCrash: (@MainActor @Sendable () -> Void)?
    func load(
        _ configuration: EngineConfiguration, onCrash: @escaping @MainActor @Sendable () -> Void
    ) async throws -> any EngineClient {
        loads += 1
        loading?()
        return Client(factory: self, configuration: configuration, crash: onCrash)
    }
}

@MainActor
final class Clipboard: TranscriptClipboard, FocusCapturing {
    var take: Take!
    var focus: (() -> Void)?
    var changes = 0
    var items = [String]()
    func write(_ text: String, allowClipboardHistory: Bool) throws {
        if take.fault == .writeFailed { throw FocusError.clipboardUnavailable }
        Check.require(!allowClipboardHistory, "private flag lost")
        items.append(text)
        changes += 1
    }
    func captureAtStop() -> FocusTicket {
        let revision = changes
        let receipt = SubmissionReceipt { [weak self] in self?.changes == revision }
        let disposition: FocusDisposition = take.method == 1 ? .secure : .unavailable
        return FocusTicket(receipt: receipt) { [weak self] in
            self?.focus?()
            return FocusResult(target: nil, disposition: disposition)
        }
    }
    func service() -> InsertionService {
        InsertionService(
            focus: self, clipboard: self,
            options: {
                InsertionOptions(
                    simulateTyping: false, sendOnShift: false, restoreClipboard: true,
                    allowClipboardHistory: false)
            }, accessibilityGranted: { true }, shiftHeld: { false })
    }
}
