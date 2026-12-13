import AppKit
import Combine
import LightTTSCore
import LightTTSRuntime

/// Main-actor owner of the library. The archive serializes file work. A committed
/// take survives the next record/cancel and is no longer owned by its session.
@MainActor
final class HistoryLibrary {
    private lazy var archive = HistoryArchive { [weak self] in
        Diagnostics.shared.record(.historyFailed)
        self?.warning = "Some old audio files could not be removed. Check the Library folder."
    }
    private var fixedFolder: URL?
    private let models: ModelSession
    private let recording: () -> Bool
    private let report: (String) -> Void
    private let changed: () -> Void

    @Published private(set) var entries: [HistoryEntry] = []
    var warning: String? { willSet { changed() } }
    private(set) var migration: Progress? { willSet { changed() } }
    private(set) var reprocessingID: UUID? { willSet { changed() } }
    private(set) var processingError: (id: UUID, message: String)? { willSet { changed() } }
    private var regeneration: Task<Void, Never>?
    private var pending = 0
    private var closed = false
    var preparationHook: (() -> Void)?
    private var unsaved = 0
    private var unsavedBytes = 0
    private(set) var needsRetry = false
    private var retrying = false
    private var queuedWrites: UInt64 = 0
    var canAcceptRecording: Bool {
        pending + unsaved < 8 && unsavedBytes < 32 * 1024 * 1024
    }

    /// Preserve every failed write. At capacity, retry on user activity instead
    /// of accumulating unbounded PCM or polling a disconnected history volume.
    func retry() {
        guard needsRetry, !retrying, migration == nil else { return }
        Diagnostics.shared.trace(
            .historyRetry, value: .count(unsaved), attempt: Diagnostics.outsideTake)
        retrying = true
        queuedWrites &+= 1
        archive.save(entries, to: url, fallback: fallback) { [weak self] result in
            self?.retrying = false
            self?.saved(result)
        }
    }

    private(set) lazy var playback = HistoryPlayback(scheduler: NativeTranscriptionScheduler()) {
        [weak self] change in
        if change == .failed { self?.report("Could not play the recording.") }
        self?.changed()
    }

    init(
        models: ModelSession, recording: @escaping () -> Bool,
        report: @escaping (String) -> Void, changed: @escaping () -> Void, fixedFolder: URL? = nil
    ) {
        self.fixedFolder = fixedFolder
        self.models = models
        self.recording = recording
        self.report = report
        self.changed = changed
    }

    private let fixture =
        CommandLine.arguments.contains("--ui-fixture")
        || !(ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] ?? "").isEmpty
    var url: URL {
        if let fixedFolder { return fixedFolder.appendingPathComponent("history.json") }
        #if LIGHTTTS_EXERCISE
            if fixture { return HostedInteraction.historyURL }
        #endif
        #if LIGHTTTS_CHECKS
            // Foundation can ignore TMPDIR on macOS. Isolate each check run.
            if fixture, let root = ProcessInfo.processInfo.environment["TMPDIR"], !root.isEmpty {
                return URL(fileURLWithPath: root, isDirectory: true)
                    .appendingPathComponent("LightTTS-Fixture/history.json")
            }
        #endif
        let configured = UserDefaults.standard.string(forKey: "historyFolder")
        let folder =
            fixture
            ? FileManager.default.temporaryDirectory.appendingPathComponent(
                "LightTTS-Fixture", isDirectory: true)
            : configured.map { URL(fileURLWithPath: $0, isDirectory: true) }
                ?? ModelStore.directory.deletingLastPathComponent()
        return folder.appendingPathComponent("history.json")
    }

    private var loading = false

    func beginLoading() {
        loading = true
        Diagnostics.shared.trace(.historyLoading, attempt: Diagnostics.outsideTake)
        archive.beginLoading(from: url, read: Self.read)
    }

    func finishLoading() async {
        let initial = await archive.loaded()
        loading = false
        // No snapshot was installed. The serial archive must keep merging the
        // original rows into any pending retry, even after an early quit.
        guard !closed else { return }
        archive.installed()
        if initial.unreadable {
            Diagnostics.shared.record(.historyFailed)
            warning =
                "Could not read Library. The original index will be preserved before saving new recordings."
        }
        install(initial.entries)
        if !initial.unreadable {
            Diagnostics.shared.trace(.historyLoaded, attempt: Diagnostics.outsideTake)
        }
    }

    nonisolated private static func read(from historyURL: URL) throws -> [HistoryEntry] {
        if CommandLine.arguments.contains("--ui-fixture") {
            var sample = HistoryEntry(
                text: "A short sample transcription for the settings preview.", date: Date())
            sample.inputName = "Sample microphone"
            sample.modelName = "Whisper Tiny"
            sample.recordingDuration = 2.7
            sample.processingDuration = 0.4
            sample.mode = "Voice to text"
            if CommandLine.arguments.contains("--history-detail"),
                let source = ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"],
                !source.isEmpty
            {
                let directory = historyURL.deletingLastPathComponent().appendingPathComponent(
                    "Recordings", isDirectory: true)
                let name = sample.id.uuidString + ".wav"
                try? FileManager.default.createDirectory(
                    at: directory, withIntermediateDirectories: true)
                if (try? FileManager.default.copyItem(
                    at: URL(fileURLWithPath: source), to: directory.appendingPathComponent(name)))
                    != nil
                {
                    sample.audioFile = name
                    if let samples = try? AudioFileReader.read(URL(fileURLWithPath: source)) {
                        sample.segments = AudioProcessing.speechSegments(samples)
                        sample.waveform = AudioProcessing.waveform(samples)
                    }
                }
            }
            return [
                sample,
                HistoryEntry(
                    text:
                        "Another example recording, shown here with enough text to wrap onto a second line.",
                    date: Date()),
                HistoryEntry(
                    text: "An earlier example transcription.",
                    date: Calendar.current.date(byAdding: .day, value: -1, to: Date())!),
            ]

        }
        let history = try JSONDecoder().decode(
            [HistoryEntry].self, from: Data(contentsOf: historyURL, options: .mappedIfSafe))
        return Array(history.prefix(500))
    }

    func install(_ loaded: [HistoryEntry]) {
        guard !closed else { return }
        entries =
            CommandLine.arguments.contains("--ui-fixture") && loaded.count >= 5000
            ? loaded : HistoryArchive.Initial(entries: loaded, unreadable: false).merging(entries)
        if !CommandLine.arguments.contains("--ui-fixture") { prune() }
    }

    func commit(_ entry: HistoryEntry, samples: [Float]?) {
        commit(entry, audio: samples.map(PCM16k.init(samples:)))
    }

    func commit(
        _ entry: HistoryEntry, audio samples: PCM16k?,
        owner: Diagnostics.Attempt = Diagnostics.shared.context()
    ) {
        guard !entries.contains(where: { $0.id == entry.id }) else { return }
        var item = entry
        if samples != nil { item.audioFile = item.id.uuidString + ".wav" }
        entries.insert(
            item, at: entries.firstIndex(where: { $0.date <= item.date }) ?? entries.endIndex)
        if entries.count > 500 {
            discard(Array(entries.dropFirst(500)))
            entries.removeLast(entries.count - 500)
        }
        _ = pruneExpired()
        guard let samples, let file = item.audioFile, entries.contains(where: { $0.id == item.id })
        else { return save(owner: owner) }
        pending += 1
        Diagnostics.shared.trace(.historyQueued, value: .count(pending), attempt: owner)
        let id = item.id
        queuedWrites &+= 1
        archive.save(
            entries, to: url, fallback: fallback,
            recording: .init(id: id, file: file, samples: samples), prepare: preparationHook
        ) { [weak self] result in
            guard let self else { return }
            self.saved(result, owner: owner)
            self.pending -= 1
            if let index = self.entries.firstIndex(where: { $0.id == id }) {
                var item = self.entries[index]
                item.segments = result.metadata?.segments
                item.waveform = result.metadata?.waveform
                self.entries[index] = item
            }
            self.resumeIfReady()
        }
    }

    func changeFolder(_ destination: URL) throws {
        let source = url.deletingLastPathComponent().standardizedFileURL.resolvingSymlinksInPath()
        let destination = destination.standardizedFileURL.resolvingSymlinksInPath()
        guard source != destination else { return }
        guard !closed, !loading, !recording(), migration == nil, pending == 0,
            reprocessingID == nil, !retrying
        else {
            throw NSError(
                domain: "LightTTS", code: 2,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Wait for the current recording or folder change to finish."
                ])
        }
        let recordings = source.appendingPathComponent("Recordings", isDirectory: true).path
        guard destination.path != recordings, !destination.path.hasPrefix(recordings + "/") else {
            throw NSError(
                domain: "LightTTS", code: 3,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Choose a folder outside the current Recordings folder."
                ])
        }
        playback.stop()
        let progress = Progress(totalUnitCount: 0)
        progress.isCancellable = true
        migration = progress
        Diagnostics.shared.trace(.historyMove, attempt: Diagnostics.outsideTake)
        archive.copyFolder(from: source, to: destination, progress: progress) {
            [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                Diagnostics.shared.trace(.historyMoved, attempt: Diagnostics.outsideTake)
                // After the copy, the serial archive still owns unsaved PCM.
                // Retry it in the new folder along with the in-memory index.
                if self.fixedFolder != nil {
                    self.fixedFolder = destination
                } else {
                    UserDefaults.standard.set(destination.path, forKey: "historyFolder")
                }
                self.save()
            case .failure(let error):
                Diagnostics.shared.trace(.historyMoveFailed, attempt: Diagnostics.outsideTake)
                if !(error is CancellationError) {
                    self.report("Could not change folder: " + error.localizedDescription)
                }
            }
            self.migration = nil
            self.prune()
        }
    }

    func prune() {
        if migration == nil, pruneExpired() { save() }
    }

    private func pruneExpired() -> Bool {
        let days = UserDefaults.standard.integer(forKey: "historyRetentionDays")
        guard days > 0, let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())
        else { return false }
        let removed = entries.filter { $0.date < cutoff }
        guard !removed.isEmpty else { return false }
        Diagnostics.shared.trace(.historyExpired, attempt: Diagnostics.outsideTake)
        discard(removed)
        entries.removeAll { $0.date < cutoff }
        return true
    }

    func audioURL(_ item: HistoryEntry) -> URL? {
        guard let file = item.audioFile, file == item.id.uuidString + ".wav" else { return nil }
        let path = url.deletingLastPathComponent().appendingPathComponent(
            "Recordings", isDirectory: true
        ).appendingPathComponent(file)
        return FileManager.default.fileExists(atPath: path.path) ? path : nil
    }

    func togglePlayback(_ item: HistoryEntry, segment: RecordingSegment? = nil) {
        guard !closed, !recording(), migration == nil else { return }
        playback.toggle(id: item.id, segment: segment) {
            guard let path = audioURL(item) else { throw CocoaError(.fileReadNoSuchFile) }
            return try NativeRecordingPlayer(url: path)
        }
    }

    func processAgain(_ item: HistoryEntry) {
        Diagnostics.shared.trace(.reprocessRequested, attempt: Diagnostics.outsideTake)
        guard !closed, reprocessingID == nil, migration == nil,
            entries.contains(where: { $0.id == item.id })
        else { return }
        reprocessingID = item.id
        processingError = nil
        models.historyRequest = models.selected()
        resumeIfReady()
    }

    /// A new recording has priority. Keep the model selected when the user
    /// clicked Process Again, even if audio preparation is still in flight.
    func resumeIfReady() {
        guard !closed, let id = reprocessingID, regeneration == nil,
            pending == 0, !recording()
        else { return }
        regeneration = Task {
            defer { clearRegeneration() }
            do {
                try Task.checkCancellation()
                guard let request = models.historyRequest else {
                    throw SpeechError.model("Download a model in Models settings first.")
                }
                guard let item = entries.first(where: { $0.id == id }), let file = audioURL(item)
                else { throw SpeechError.audio("Recording audio is unavailable.") }
                let start = ProcessInfo.processInfo.systemUptime
                let remove = UserDefaults.standard.bool(forKey: "removeSilence")
                let normalize = UserDefaults.standard.bool(forKey: "normalizeAudio")
                let samples = try await Task.detached(priority: .userInitiated) {
                    AudioProcessing.apply(
                        try AudioFileReader.read(file), removeSilence: remove, normalize: normalize)
                }.value
                try Task.checkCancellation()
                let text = try await models.engine.transcribe(
                    PCM16k(samples: samples), using: request.configuration,
                    purpose: .history(entryID: id))
                try Task.checkCancellation()
                guard !text.isEmpty else { throw SpeechError.audio("No speech detected.") }
                if let index = entries.firstIndex(where: { $0.id == id }) {
                    var updated = entries[index]
                    updated.text = text
                    updated.mode = "Voice to text"
                    updated.modelName = request.model.name
                    updated.processingDuration = ProcessInfo.processInfo.systemUptime - start
                    entries[index] = updated
                    save()
                }
            } catch {
                if !Task.isCancelled { processingError = (id, error.localizedDescription) }
            }
        }
    }

    private func clearRegeneration() {
        reprocessingID = nil
        models.historyRequest = nil
        regeneration = nil
    }

    func delete(_ id: UUID) {
        guard migration == nil, let index = entries.firstIndex(where: { $0.id == id }) else {
            return
        }
        Diagnostics.shared.trace(.historyDeleted, attempt: Diagnostics.outsideTake)
        discard([entries.remove(at: index)])
        save()
    }

    private func discard(_ items: [HistoryEntry]) {
        if let id = reprocessingID, items.contains(where: { $0.id == id }) {
            regeneration?.cancel()
            if regeneration == nil { clearRegeneration() }
        }
        if let id = playback.playingID, items.contains(where: { $0.id == id }) { playback.stop() }
        if let error = processingError, items.contains(where: { $0.id == error.id }) {
            processingError = nil
        }
        let directory = url.deletingLastPathComponent().appendingPathComponent(
            "Recordings", isDirectory: true)
        let names = items.compactMap { item -> String? in
            guard let name = item.audioFile, name == item.id.uuidString + ".wav" else { return nil }
            return name
        }
        if !names.isEmpty { archive.delete(names, in: directory) }
    }

    private var fallback: URL? {
        guard fixedFolder == nil, UserDefaults.standard.string(forKey: "historyFolder") != nil,
            !fixture
        else {
            return nil
        }
        return ModelStore.directory.deletingLastPathComponent()
    }

    func save(owner: Diagnostics.Attempt = Diagnostics.outsideTake) {
        Diagnostics.shared.trace(.historyQueued, attempt: owner)
        queuedWrites &+= 1
        archive.save(entries, to: url, fallback: fallback) { [weak self] result in
            self?.saved(result, owner: owner)
        }
    }

    private func saved(
        _ result: HistoryArchive.SaveResult, owner: Diagnostics.Attempt = Diagnostics.outsideTake
    ) {
        unsaved = result.outstanding
        unsavedBytes = result.retainedBytes
        needsRetry = result.error != nil
        let changedFolder =
            result.fellBack && result.error == nil
            && UserDefaults.standard.string(forKey: "historyFolder")
                == result.url.deletingLastPathComponent().path
        if changedFolder { UserDefaults.standard.removeObject(forKey: "historyFolder") }
        if result.fellBack { Diagnostics.shared.trace(.historyFallback, attempt: owner) }
        Diagnostics.shared.record(
            result.error == nil ? .historySaved : .historyFailed, attempt: owner)
        if let error = result.error {
            warning =
                "History could not be saved: \(error.localizedDescription). It will be retried on the next save."
        } else if result.preservedPrevious {
            let prefix =
                changedFolder ? "History folder unavailable. Using Application Support. " : ""
            warning =
                prefix
                + "An existing Library was preserved in a history-previous file in the current folder."
        } else if changedFolder {
            warning = "History folder unavailable. Using Application Support instead."
        } else if !result.fellBack, warning?.contains("History could not be saved:") == true {
            warning = nil
        }
    }

    func stopPlaybackAndReprocessing() {
        playback.stop()
        regeneration?.cancel()
        if regeneration == nil { clearRegeneration() }
    }

    func close() {
        closed = true
        stopPlaybackAndReprocessing()
    }

    private func drain(final: Bool) async {
        // A folder move or a late initial read can queue a new snapshot in
        // the main-actor completion of work already ahead of this barrier.
        Diagnostics.shared.trace(.historyFlush, attempt: Diagnostics.outsideTake)
        var checkpoint: UInt64
        repeat {
            checkpoint = queuedWrites
            await archive.flush(final: final)
        } while queuedWrites != checkpoint
        Diagnostics.shared.trace(.historyFlushed, attempt: Diagnostics.outsideTake)
    }

    func flush() async {
        await drain(final: closed)
        if closed && needsRetry {
            retry()
            await drain(final: true)
        }
    }

    /// mayQuit already retried every failed write. The user may have
    /// explicitly declined another save, even if storage is now available.
    func finishApprovedQuit() async {
        await drain(final: true)
    }

    enum UnsavedDecision { case retry, stay, discard }

    /// Keep ownership of every unpersisted take until the write succeeds,
    /// the user cancels Quit, or they explicitly accept losing changes.
    func mayQuit(onFailure: () -> UnsavedDecision) async -> Bool {
        await drain(final: false)
        if needsRetry {
            retry()
            await drain(final: false)
        }
        while needsRetry {
            switch onFailure() {
            case .stay: return false
            case .discard:
                Diagnostics.shared.trace(.historyDiscarded, attempt: Diagnostics.outsideTake)
                return true
            case .retry:
                retry()
                await drain(final: false)
            }
        }
        return true
    }
}
