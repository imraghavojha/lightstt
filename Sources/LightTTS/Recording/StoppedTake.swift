import Foundation
import LightTTSCore
import LightTTSRuntime

/// One explicit Stop owns a frozen model request, immutable original audio
/// and one history ID. Later changes to the selected model affect the next take.
@MainActor
final class StoppedTake {
    enum Result {
        case noSpeech
        case fixture(Int)
        case completed(InsertionOutcome)
    }

    private let request: ModelSession.Request?
    private let focus: FocusTicket
    private let autoPaste: Bool
    private let processingStart: TimeInterval
    private let save: (HistoryEntry, PCM16k?) -> Void
    private var item: HistoryEntry
    private var original: PCM16k
    private var archiveAudio: PCM16k?
    private var began = false
    private var saved = false
    private var retired = false

    init(
        request: ModelSession.Request?, focus: FocusTicket, autoPaste: Bool, inputName: String,
        started: Date, processingStart: TimeInterval, samples: PCM16k, archiveAudio: PCM16k?,
        timingGap: InputClock.Interval = .none,
        save: @escaping (HistoryEntry, PCM16k?) -> Void
    ) {
        self.request = request
        self.focus = focus
        self.autoPaste = autoPaste
        self.processingStart = processingStart
        self.save = save
        self.original = samples
        self.archiveAudio = archiveAudio
        item = HistoryEntry(text: "", date: started)
        item.inputName = inputName
        item.modelName = request?.model.name
        item.recordingDuration = Double(samples.count) / 16_000
        item.mode = "Transcription failed"
        item.inputGapMinimumMS = timingGap.minimumMilliseconds
    }

    private func commit() {
        guard !retired, !saved else { return }
        saved = true
        save(item, archiveAudio)
        archiveAudio = nil
    }

    /// A timeout can arrive before the awaited operation returns. Revoke
    /// publication synchronously. Only failure can retain an undelivered take.
    @discardableResult
    func retire(recover: Bool) -> Bool {
        guard !retired else { return false }
        focus.receipt.onSubmit = nil
        let recoverable = recover && !saved && archiveAudio?.isEmpty == false
        if recoverable {
            Diagnostics.shared.record(.recoveryQueued)
            commit()
        }
        retired = true
        archiveAudio = nil
        original = PCM16k(samples: [])
        return recoverable
    }

    func run(
        engine: any TranscriptionServicing, insertion: any InsertionServicing,
        fixtureOnly: Bool, isCurrent: @escaping @MainActor () -> Bool,
        stage: (RecordingSession.Stage) -> Bool, claim: () -> Bool
    ) async throws -> Result {
        let active: @MainActor () -> Bool = { [weak self] in
            self?.retired == false && isCurrent()
        }
        func check() throws {
            try Task.checkCancellation()
            guard active() else { throw CancellationError() }
        }
        try check()
        guard !began else { throw CancellationError() }
        began = true
        guard let request else {
            throw SpeechError.model("Download a model in Models settings first.")
        }
        let configuration = request.configuration
        if engine.snapshot.loaded != configuration {
            guard stage(.loading) else { throw CancellationError() }
            Diagnostics.shared.record(.modelWait)
            try await engine.prepare(configuration)
            try check()
            guard stage(.processing) else { throw CancellationError() }
            Diagnostics.shared.record(.modelAvailable)
        }
        let (text, count) = try await infer(
            using: engine, configuration: configuration, check: check)
        try check()
        guard !text.isEmpty else { return .noSpeech }
        if fixtureOnly { return .fixture(count) }
        guard claim() else { throw CancellationError() }
        let attempt = focus.receipt.attempt
        Diagnostics.shared.record(.deliveryClaimed, attempt: attempt)
        item.text = text
        item.mode = "Voice to text"
        item.processingDuration = ProcessInfo.processInfo.systemUptime - processingStart

        // Commit synchronously with the first external side effect. A later
        // cancel can stop Return or readback, but must not erase that delivery.
        focus.receipt.onSubmit = { [weak self] in
            if active() {
                Diagnostics.shared.record(.submitted, attempt: attempt)
                self?.commit()
            }
        }
        LaunchTrace.mark("paste-start")
        let outcome = await insertion.deliver(
            text, to: focus, autoPaste: autoPaste, isCurrent: active)
        LaunchTrace.mark("paste-end")
        try check()
        guard outcome.delivery != .skipped else {
            Diagnostics.shared.trace(.deliveryFailed, attempt: attempt)
            throw SpeechError.audio("Could not finish inserting text.")
        }
        if outcome.delivery == .historyOnly {
            Diagnostics.shared.record(.historyOnly, attempt: attempt)
        }
        // History-only fallback has no clipboard or key event to submit.
        commit()
        return .completed(outcome)
    }

    // Keep transformed PCM and the inference request out of the insertion
    // continuation. Once the call returns only the archive owns the original.
    private func infer(
        using engine: any TranscriptionServicing, configuration: EngineConfiguration,
        check: () throws -> Void
    ) async throws -> (String, Int) {
        let remove = UserDefaults.standard.bool(forKey: "removeSilence")
        let normalize = UserDefaults.standard.bool(forKey: "normalizeAudio")
        Diagnostics.shared.trace(
            .preprocessingStarted, value: .frames(original.count), attempt: focus.receipt.attempt)
        LaunchTrace.mark("audio-processing-start")
        let samples: PCM16k
        if remove || normalize {
            samples = await Task.detached(priority: .userInitiated) { [original] in
                AudioProcessing.prepare(original, removeSilence: remove, normalize: normalize)
            }.value
        } else {
            samples = original
        }
        original = PCM16k(samples: [])
        try check()
        LaunchTrace.mark("audio-processing-end")
        Diagnostics.shared.trace(
            .preprocessingFinished, value: .frames(samples.count), attempt: focus.receipt.attempt)
        guard !samples.isEmpty else { return ("", 0) }
        LaunchTrace.mark("inference-start")
        let text = try await engine.transcribe(
            samples, using: configuration, purpose: .live)
        LaunchTrace.mark("inference-finished")
        return (text, samples.count)
    }
}
