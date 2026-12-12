import Foundation
import LightTTSRuntime

/// Own the work between a completed microphone drain and a terminal result.
/// Revoke publication synchronously, even when a helper or target has yet to
/// return. A late completion must never retire the replacement take.
@MainActor
final class TakeProcessor {
    enum Completion {
        case success(StoppedTake.Result)
        case failure(Error, recovered: Bool)
    }

    private let lifecycle: RecordingLifecycle
    private let engine: any TranscriptionServicing
    private let insertion: any InsertionServicing
    private var active: StoppedTake?
    private var task: Task<Void, Never>?

    init(
        lifecycle: RecordingLifecycle, engine: any TranscriptionServicing,
        insertion: any InsertionServicing
    ) {
        self.lifecycle = lifecycle
        self.engine = engine
        self.insertion = insertion
    }

    @discardableResult
    func submit(
        _ take: StoppedTake, for id: Int, fixtureOnly: Bool,
        completion: @escaping (Completion) -> Void
    ) -> Task<Void, Never>? {
        guard active == nil, lifecycle.transcribe(id) else { return nil }
        active = take
        LaunchTrace.mark("processing-task-enqueued")
        let current: @MainActor () -> Bool = { [weak self, weak take] in
            guard let self, let take else { return false }
            return self.active === take && self.lifecycle.generation == id
                && self.task?.isCancelled == false
        }
        task = Task { [weak self] in
            guard let self, current() else { return }
            LaunchTrace.mark("processing-task-start")
            do {
                let result = try await take.run(
                    engine: self.engine, insertion: self.insertion, fixtureOnly: fixtureOnly,
                    isCurrent: current,
                    stage: { self.lifecycle.modelStage($0, for: id) },
                    claim: { self.lifecycle.claimDelivery(for: id) })
                guard current() else { return }
                self.task = nil
                self.active = nil
                take.retire(recover: false)
                completion(.success(result))
            } catch {
                guard current() else { return }
                completion(.failure(error, recovered: self.retire(recover: true)))
            }
        }
        return task
    }

    @discardableResult
    func retire(recover: Bool) -> Bool {
        guard let take = active else { return false }
        active = nil
        let pending = task
        task = nil
        let saved = take.retire(recover: recover)
        pending?.cancel()
        if !lifecycle.delivering { engine.invalidate(modelID: nil) }
        return saved
    }
}
