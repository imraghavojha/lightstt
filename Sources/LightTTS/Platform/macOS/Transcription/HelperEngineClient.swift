import Foundation
import LightTTSCore
import LightTTSRuntime

@MainActor
final class HelperEngineClientFactory: EngineClientFactory {
    private let resolveModel: @MainActor (String) throws -> Model

    private let lifetime: DispatchGroup

    init(lifetime: DispatchGroup, resolveModel: @escaping @MainActor (String) throws -> Model) {
        self.lifetime = lifetime
        self.resolveModel = resolveModel
    }

    func load(
        _ configuration: EngineConfiguration, onCrash: @escaping @MainActor @Sendable () -> Void
    ) async throws -> any EngineClient {
        // Register before leaving the main actor. Quit can race the hop to
        // the helper queue, before posix_spawn has published a child.
        try Task.checkCancellation()
        lifetime.enter()
        defer { lifetime.leave() }
        let model = try resolveModel(configuration.modelID)
        let helper = try await HelperEngine.load(
            model, language: configuration.language, lifetime: lifetime
        ) {
            Task { @MainActor in onCrash() }
        }
        return HelperEngineClient(helper: helper)
    }
}

@MainActor
private final class HelperEngineClient: EngineClient {
    private let helper: HelperEngine

    init(helper: HelperEngine) {
        self.helper = helper
    }

    func transcribe(_ audio: PCM16k) async throws -> String {
        try await helper.transcribe(audio)
    }

    func terminate() {
        helper.terminate()
    }
}

@MainActor
private final class NativeTimerCancellation: ScheduledCancellation {
    let timer: Timer
    init(_ timer: Timer) { self.timer = timer }
    func cancel() { timer.invalidate() }
}

@MainActor
struct NativeTranscriptionScheduler: InputScheduling {
    var sampleTime: @Sendable () -> TimeInterval { { ProcessInfo.processInfo.systemUptime } }
    var wallTime: Date { Date() }
    var monotonicTime: TimeInterval { ProcessInfo.processInfo.systemUptime }
    func schedule(after delay: TimeInterval, _ action: @escaping @MainActor () -> Void)
        -> any ScheduledCancellation
    {
        let timer = Timer(timeInterval: delay, repeats: false) { _ in
            Task { @MainActor in action() }
        }
        timer.tolerance = 0
        RunLoop.main.add(timer, forMode: .common)
        return NativeTimerCancellation(timer)
    }
}

@MainActor
func makeNativeTranscriptionService(
    lifetime: DispatchGroup,
    resolveModel: @escaping @MainActor (String) throws -> Model,
    onFailure: @escaping @MainActor (String) -> Void
) -> TranscriptionService {
    TranscriptionService(
        factory: HelperEngineClientFactory(lifetime: lifetime, resolveModel: resolveModel),
        scheduler: NativeTranscriptionScheduler(), onFailure: onFailure
    )
}
