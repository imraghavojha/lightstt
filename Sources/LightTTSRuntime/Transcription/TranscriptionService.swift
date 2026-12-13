import Foundation

@MainActor
public final class TranscriptionService: TranscriptionServicing {
    private let factory: any EngineClientFactory
    private let scheduler: any RuntimeScheduling
    private let onFailure: @MainActor (String) -> Void
    private var policy = ModelResidencyPolicy(keepLoaded: true, onACPower: true, unloadAfter: 300)
    private var phase: RecordingPhase = .idle
    private var client: (any EngineClient)?
    private var loaded: EngineConfiguration?
    private var warming: EngineConfiguration?
    private var warmTask: Task<Void, Error>?
    private var warmWaiters: Set<UUID> = []
    private var generation = UUID()
    private var timer: (any ScheduledCancellation)?
    private var timerID: UInt64 = 0
    private var closed = false
    private struct Selection {
        let configuration: EngineConfiguration?
    }
    private var deferredSelection: Selection?
    private var replacement: (model: EngineConfiguration, ticket: any ScheduledCancellation)?
    private var borrowed: EngineConfiguration?
    private var liveUses = 0
    private var historyClients: [UUID: any EngineClient] = [:]
    private var historyLoads: [UUID: Task<Void, Error>] = [:]
    private var historyGeneration = UUID()
    private var observers: [UUID: AsyncStream<TranscriptionSnapshot>.Continuation] = [:]

    public init(
        factory: any EngineClientFactory, scheduler: any RuntimeScheduling,
        onFailure: @escaping @MainActor (String) -> Void = { _ in }
    ) {
        self.factory = factory
        self.scheduler = scheduler
        self.onFailure = onFailure
    }

    public var snapshot: TranscriptionSnapshot {
        TranscriptionSnapshot(loaded: loaded, warming: warming)
    }

    public func snapshots() -> AsyncStream<TranscriptionSnapshot> {
        let id = UUID()
        return AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            if closed {
                continuation.yield(snapshot)
                continuation.finish()
                return
            }
            observers[id] = continuation
            continuation.yield(snapshot)
            continuation.onTermination = { [weak self] _ in
                Task { @MainActor in self?.observers.removeValue(forKey: id) }
            }
        }
    }

    private func publish() {
        let value = snapshot
        for observer in observers.values {
            observer.yield(value)
        }
    }

    /// The model selected at Stop owns that take until delivery or cancellation.
    /// Changes while loading or processing are coalesced to the final selection.
    /// A missing selection means the model is unavailable or was removed.
    public func select(_ configuration: EngineConfiguration?) {
        guard !closed else { return }
        if case .processing = phase {
            deferredSelection = Selection(configuration: configuration)
            return
        }
        deferredSelection = nil
        guard let configuration else {
            clearLive()
            return
        }
        if phase == .starting || phase == .recording {
            warm(configuration)
        } else if borrowed == configuration {
            // History can return the same client after an idle power event
            // or popup dismissal. A real Start above still gets a free slot.
            return
        } else if !policy.onACPower {
            if loaded != configuration && warming != configuration { clearLive() }
        } else if warming != nil || replacement != nil {
            guard warming != configuration, replacement?.model != configuration else { return }
            coalesceReplacement(configuration)
        } else {
            warm(configuration)
        }
    }

    /// Only coalesce another idle selection while a speculative load is
    /// already being replaced. Retire the obsolete child immediately.
    /// A normal switch, recording, prepare or transcribe never waits here.
    private func coalesceReplacement(_ model: EngineConfiguration) {
        clearLive()
        let token = generation
        let ticket = scheduler.schedule(after: 0.08) { [weak self] in
            guard let self, self.generation == token, self.replacement?.model == model else {
                return
            }
            self.warm(model)
        }
        replacement = (model, ticket)
    }

    /// Starts a speculative load. Reusing a load does not extend its idle timeout.
    /// Callers initiate warming on AC connection and handle load or crash errors in their UI.
    public func warm(_ configuration: EngineConfiguration) {
        if closed || loaded == configuration || warming == configuration {
            return
        }
        clearLive()
        let token = generation
        let owner = Diagnostics.shared.context()
        Diagnostics.shared.record(.warming, attempt: owner)
        warming = configuration
        publish()
        let factory = self.factory
        warmTask = Task { [weak self] in
            do {
                try Task.checkCancellation()
                let engine = try await factory.load(configuration) { [weak self] in
                    self?.crashed(token: token)
                }
                guard let self, self.generation == token else {
                    engine.terminate()
                    throw CancellationError()
                }
                self.client = engine
                Diagnostics.shared.record(.ready, attempt: owner)
                self.loaded = configuration
                self.warming = nil
                self.warmTask = nil
                self.publish()
                self.resetTimer()
                return
            } catch {
                if let self, self.generation == token {
                    // A failed load and the child's exit callback can arrive in either order.
                    self.generation = UUID()
                    self.warming = nil
                    self.warmTask = nil
                    self.warmWaiters.removeAll()
                    self.publish()
                    self.resetTimer()
                    if !(error is CancellationError) {
                        Diagnostics.shared.record(.engineFailure, attempt: owner)
                        self.onFailure(error.localizedDescription)
                    }
                }
                throw error
            }
        }
        resetTimer()
    }

    public func prepare(_ configuration: EngineConfiguration) async throws {
        try Task.checkCancellation()
        warm(configuration)
        if loaded == configuration { return }
        guard let task = warmTask else { throw CancellationError() }
        let token = generation
        let waiter = UUID()
        warmWaiters.insert(waiter)
        defer { warmWaiters.remove(waiter) }
        try await withTaskCancellationHandler {
            try await task.value
            if Task.isCancelled {
                cancelWarmWaiter(waiter, token: token)
                throw CancellationError()
            }
            guard generation == token, loaded == configuration else { throw CancellationError() }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.cancelWarmWaiter(waiter, token: token)
            }
        }
    }

    private func cancelWarmWaiter(_ waiter: UUID, token: UUID) {
        guard generation == token, warmWaiters.remove(waiter) != nil else { return }
        if warmWaiters.isEmpty { clearLive() }
    }

    /// Callers serialize or defer history work when their recording workflow requires it.
    public func transcribe(
        _ audio: PCM16k, using configuration: EngineConfiguration, purpose: TranscriptionPurpose
    ) async throws -> String {
        try Task.checkCancellation()
        guard !closed else { throw CancellationError() }
        switch purpose {
        case .history:
            // A speculative load already in progress belongs to dictation.
            // Observe its completion without acquiring cancellation rights.
            // Cancellation of a stream iterator is independent of the loader.
            if canBorrow, warming == configuration {
                let token = generation
                for await state in snapshots() {
                    if generation != token || state.warming != configuration { break }
                }
                try Task.checkCancellation()
                guard !closed else { throw CancellationError() }
            }
            // Reuse an idle resident helper. A concurrent live request must keep
            // independent cancellation and must never wait behind history work.
            if canBorrow, loaded == configuration, let engine = client {
                return try await borrowForHistory(
                    audio, using: engine, configuration: configuration)
            }
            return try await transcribeHistory(audio, configuration: configuration)
        case .live:
            liveUses += 1
            cancelTimer()
            defer {
                liveUses -= 1
                resetTimer()
            }
            warm(configuration)
            let token = generation
            do {
                try await prepare(configuration)
                guard let engine = client, generation == token else { throw CancellationError() }
                let owner = Diagnostics.shared.context()
                Diagnostics.shared.record(.inference, attempt: owner)
                let result = try await withTaskCancellationHandler {
                    try await engine.transcribe(audio)
                } onCancel: {
                    Task { @MainActor [weak self] in
                        if self?.generation == token { self?.clearLive() }
                    }
                }
                try Task.checkCancellation()
                guard generation == token else { throw CancellationError() }
                Diagnostics.shared.record(.reply, attempt: owner)
                if !policy.onACPower && !policy.keepLoaded { clearLive() }
                return result
            } catch {
                if !(error is CancellationError), generation == token { clearLive() }
                throw error
            }
        }
    }

    private var canBorrow: Bool { liveUses == 0 && (phase == .idle || phase == .done) }

    /// A resident engine can work on history until a new recording needs the
    /// live slot. Never queue that recording behind an unbounded history request.
    private func borrowForHistory(
        _ audio: PCM16k, using engine: any EngineClient, configuration: EngineConfiguration
    ) async throws -> String {
        let id = UUID()
        let token = generation
        let history = historyGeneration
        cancelTimer()
        historyClients[id] = engine
        borrowed = configuration
        client = nil
        loaded = nil
        publish()
        defer {
            if generation == token {
                borrowed = nil
                if client == nil { generation = UUID() }
            }
            historyClients.removeValue(forKey: id)?.terminate()
        }
        return try await withTaskCancellationHandler {
            let result = try await engine.transcribe(audio)
            try Task.checkCancellation()
            guard historyGeneration == history else { throw CancellationError() }
            if token == generation, policy.keepLoaded || policy.onACPower {
                client = historyClients.removeValue(forKey: id)
                loaded = configuration
                publish()
                resetTimer()
            }
            return result
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.historyClients.removeValue(forKey: id)?.terminate()
            }
        }
    }

    private func transcribeHistory(
        _ audio: PCM16k, configuration: EngineConfiguration
    ) async throws -> String {
        let id = UUID()
        let token = historyGeneration
        let factory = self.factory
        let load = Task { [weak self] in
            try Task.checkCancellation()
            let engine = try await factory.load(configuration, onCrash: {})
            guard let self, !Task.isCancelled, token == self.historyGeneration else {
                engine.terminate()
                throw CancellationError()
            }
            self.historyClients[id] = engine
        }
        historyLoads[id] = load
        defer {
            historyLoads.removeValue(forKey: id)
            historyClients.removeValue(forKey: id)?.terminate()
        }
        return try await withTaskCancellationHandler {
            try await load.value
            try Task.checkCancellation()
            guard token == historyGeneration, let engine = historyClients[id] else {
                throw CancellationError()
            }
            let result = try await engine.transcribe(audio)
            try Task.checkCancellation()
            guard token == historyGeneration else { throw CancellationError() }
            return result
        } onCancel: {
            Task { @MainActor [weak self] in
                load.cancel()
                self?.historyClients.removeValue(forKey: id)?.terminate()
            }
        }
    }

    /// Callers must report power, preference, and recording phase changes as they occur.
    /// Callers provide preference defaults and refresh them when they change. A completed
    /// recording remains non-idle until the caller reports idle or error.
    public func updateResidency(policy: ModelResidencyPolicy, phase: RecordingPhase) {
        self.policy = policy
        self.phase = phase
        if let model = replacement?.model {
            if phase == .starting || phase == .recording {
                warm(model)
            } else if !policy.onACPower {
                clearLive()
            }
        }
        if let change = deferredSelection {
            select(change.configuration)
        }
        resetTimer()
    }

    public func invalidate(modelID: String?) {
        guard
            modelID == nil || loaded?.modelID == modelID || warming?.modelID == modelID
                || borrowed?.modelID == modelID || replacement?.model.modelID == modelID
        else {
            return
        }
        clearLive()
    }

    public func shutdown() {
        guard !closed else { return }
        closed = true
        deferredSelection = nil
        clearLive()
        for observer in observers.values { observer.finish() }
        observers.removeAll()
        historyGeneration = UUID()
        for load in historyLoads.values { load.cancel() }
        historyLoads.removeAll()
        for engine in historyClients.values { engine.terminate() }
        historyClients.removeAll()
    }

    private func crashed(token: UUID) {
        guard token == generation else { return }
        clearLive()
        Diagnostics.shared.record(.engineFailure)
        onFailure("Speech engine exited unexpectedly. Try recording again.")
    }

    private func clearLive() {
        generation = UUID()
        borrowed = nil
        replacement?.ticket.cancel()
        replacement = nil
        cancelTimer()
        warmTask?.cancel()
        warmTask = nil
        warmWaiters.removeAll()
        if let client {
            Diagnostics.shared.trace(.modelUnloadRequested)
            Diagnostics.shared.record(.unloaded)
            client.terminate()
            self.client = nil
        }
        loaded = nil
        warming = nil
        publish()
    }

    private func cancelTimer() {
        // Invalidating a Timer does not retract an already enqueued action.
        timerID &+= 1
        timer?.cancel()
        timer = nil
    }

    private func resetTimer() {
        cancelTimer()
        guard liveUses == 0, client != nil || warmTask != nil,
            let delay = policy.idleUnloadDelay(for: phase)
        else { return }
        if delay == 0 {
            clearLive()
        } else {
            let token = timerID
            timer = scheduler.schedule(after: delay) { [weak self] in
                guard let self, self.timerID == token, self.liveUses == 0,
                    self.policy.idleUnloadDelay(for: self.phase) != nil
                else { return }
                self.clearLive()
            }
        }
    }
}
