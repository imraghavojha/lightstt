import Foundation
import LightTTSRuntime

/// Couples a verified input and its media ownership to the existing lifecycle.
/// No separate state machine. The same generation must own each side effect,
/// including the ones that follow synchronous UI or driver callbacks.
@MainActor
final class LiveCapture {
    enum Event {
        case opened(InputRoute)
        case ready
        case warning(String?)
        case signal(InputRoute, InputHealth.Signal)
        case level(Float)
        case failure(InputSession.Failure)
        case interrupting(InputSession.Failure)
        case interrupted(InputSession.Failure, String, Date, CapturedAudio?)
    }
    struct Stop {
        let id: Int
        let context: RecordingLifecycle.Capture
        let name: String
    }

    private let lifecycle: RecordingLifecycle
    private let input: InputSession
    private let media: any AudioDucking

    init(lifecycle: RecordingLifecycle, input: InputSession, media: any AudioDucking) {
        self.lifecycle = lifecycle
        self.input = input
        self.media = media
    }

    private func recording(_ id: Int) -> Bool {
        lifecycle.generation == id && lifecycle.stage == .recording
    }

    func start(
        _ id: Int, deviceUID: String, permission: @escaping @MainActor () async -> Bool,
        options: @escaping @MainActor (InputRoute) -> DuckingOptions,
        observe: @escaping @MainActor (Event) -> Void
    ) {
        guard lifecycle.generation == id, lifecycle.stage == .starting else { return }
        input.start(deviceUID: deviceUID, permission: permission) { [weak self] event in
            guard let self, lifecycle.generation == id else { return }
            switch event {
            case .opened(let route):
                LaunchTrace.mark("capture-started")
                guard lifecycle.opened(id) else { return }
                observe(.opened(route))
                guard recording(id) else { return }
                let policy = options(route)
                guard recording(id) else { return }
                media.begin(session: SessionID(generation: UInt64(id)), options: policy) {
                    [weak self] warning in
                    if self?.recording(id) == true { observe(.warning(warning)) }
                }
                if recording(id) { observe(.ready) }
            case .signal(let signal):
                if recording(id), let route = input.route { observe(.signal(route, signal)) }
            case .level(let level):
                if recording(id) { observe(.level(level)) }
            case .failure(let fault):
                guard let context = lifecycle.capture, let name = input.route?.name else {
                    if lifecycle.stage == .starting { observe(.failure(fault)) }
                    return
                }
                // Mid-take failure can recover the sealed audio to the Library,
                // never pass it to the ordinary transcription pipeline.
                guard lifecycle.drain(id, fault: fault) else { return }
                observe(.interrupting(fault))
                guard lifecycle.generation == id else { return }
                drain(id) { audio in
                    observe(.interrupted(fault, name, context.started, audio))
                }
            }
        }
    }

    /// Stop accepting input *before* the potentially slow focus lookup. Carry
    /// the original token across that call, including cancellation or restart.
    func seal() -> Stop? {
        guard let context = lifecycle.capture else { return nil }
        let stop = Stop(
            id: lifecycle.generation, context: context, name: input.route?.name ?? "Audio file")
        Diagnostics.shared.record(.stop)
        LaunchTrace.mark("stop-enter")
        input.seal()
        Diagnostics.shared.record(.draining)
        return recording(stop.id) ? stop : nil
    }

    @discardableResult
    func finish<Request>(
        _ stop: Stop, prepare: () -> Request,
        completion: @escaping @MainActor (Request, CapturedAudio?) -> Void
    ) -> Bool {
        guard lifecycle.drain(stop.id) else { return false }
        let request = prepare()
        guard lifecycle.generation == stop.id, lifecycle.deadline == .draining else { return false }
        drain(stop.id) { audio in completion(request, audio) }
        return lifecycle.generation == stop.id
    }

    private func drain(_ id: Int, completion: @escaping @MainActor (CapturedAudio?) -> Void) {
        input.finish { [weak self] audio in
            guard let self, lifecycle.generation == id else { return }
            completion(audio)
        }
        media.end(session: SessionID(generation: UInt64(id)))
    }

    func cancel() {
        let id = lifecycle.generation
        input.cancel()
        media.end(session: SessionID(generation: UInt64(id)))
    }
}
