import Foundation
import LightTTSCore
import LightTTSRuntime

struct HistoryEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    var text: String
    let date: Date
    var audioFile: String? = nil
    var inputName: String? = nil
    var modelName: String? = nil
    var recordingDuration: Double? = nil
    var processingDuration: Double? = nil
    var mode: String? = nil
    var inputGapMinimumMS: UInt16? = nil
    var segments: [RecordingSegment]? = nil
    var waveform: [Float]? = nil
}

/// The serial queue owns recordings, migration, retries and the metadata needed
/// by snapshots queued before the main actor received their preparation results.
final class HistoryArchive: @unchecked Sendable {
    struct Recording {
        let id: UUID
        let file: String
        let samples: PCM16k
    }
    struct Metadata {
        let segments: [RecordingSegment]
        let waveform: [Float]
    }
    struct SaveResult {
        let url: URL
        let fellBack: Bool
        let error: Error?
        let metadata: Metadata?
        let outstanding: Int
        let retainedBytes: Int
    }

    private let queue = DispatchQueue(label: "com.lighttts.history", qos: .utility)
    private let index = HistoryIndex()
    private let persistence = HistoryPersistence()
    private var pending: [UUID: Metadata] = [:]
    private var cleanup = RecordingCleanup()
    private let onCleanupFailure: @MainActor @Sendable () -> Void

    init(onCleanupFailure: @escaping @MainActor @Sendable () -> Void = {}) {
        self.onCleanupFailure = onCleanupFailure
    }

    private func reportCleanupFailure() {
        DispatchQueue.main.async { [onCleanupFailure] in onCleanupFailure() }
    }

    struct Initial {
        let entries: [HistoryEntry]
        let unreadable: Bool

        func merging(_ new: [HistoryEntry]) -> [HistoryEntry] {
            var seen = Set(new.map(\.id))
            return Array((new + entries.filter { seen.insert($0.id).inserted }).prefix(500))
        }
    }

    // Start the read on the same queue as all writes, before the application
    // can accept its first recording. Saves queued before the UI receives the
    // library include those original rows, even during immediate termination.
    private var initial: Initial?

    func beginLoading(from url: URL, read: @escaping (URL) throws -> [HistoryEntry]) {
        queue.async { [self] in
            do {
                initial = Initial(entries: try read(url), unreadable: false)
            } catch CocoaError.fileReadNoSuchFile {
                initial = Initial(entries: [], unreadable: false)
            } catch {
                index.preserveBeforeWriting(url)
                initial = Initial(entries: [], unreadable: true)
            }
        }
    }

    func loaded() async -> Initial {
        await withCheckedContinuation { continuation in
            queue.async { [self] in
                guard let initial else { preconditionFailure("Missing initial Library read") }
                continuation.resume(returning: initial)
            }
        }
    }

    func installed() {
        queue.async { [self] in
            initial = nil
            if !cleanup.finish() { reportCleanupFailure() }
        }
    }

    func flush(final: Bool = false) async {
        await withCheckedContinuation { continuation in
            // Observe the main-actor completions as well as the I/O barrier.
            queue.async { [self] in
                if final && !cleanup.finish() { reportCleanupFailure() }
                DispatchQueue.main.async { continuation.resume() }
            }
        }
    }

    func delete(_ names: [String], in directory: URL) {
        queue.async { [self] in
            for name in names {
                guard let id = RecordingCleanup.recordingID(name) else { continue }
                persistence.discardRecording(named: name)
                pending.removeValue(forKey: id)
                cleanup.stage(id, in: directory)
            }
        }
    }

    func save(
        _ snapshot: [HistoryEntry], to url: URL, fallback: URL?,
        recording: Recording? = nil, prepare: (() -> Void)? = nil,
        completion: @escaping @MainActor (SaveResult) -> Void
    ) {
        queue.async { [self] in
            prepare?()
            if let recording {
                pending[recording.id] = Metadata(
                    segments: recording.samples.withSamples { AudioProcessing.speechSegments($0) },
                    waveform: recording.samples.withSamples { AudioProcessing.waveform($0) })
                persistence.enqueueRecording(
                    named: recording.file,
                    bytes: recording.samples.count * MemoryLayout<Float>.stride
                ) { file in
                    try recording.samples.withSamples { try RecordingWAV.write($0, to: file) }
                }
            }

            var entries = initial?.merging(snapshot) ?? snapshot
            if !pending.isEmpty {
                for index in entries.indices {
                    let id = entries[index].id
                    guard let metadata = pending[id] else { continue }
                    if entries[index].waveform != nil {
                        pending.removeValue(forKey: id)
                    } else {
                        entries[index].segments = metadata.segments
                        entries[index].waveform = metadata.waveform
                    }
                }
            }
            let metadata = recording.flatMap { pending[$0.id] }
            let write = persistence.save(in: url.deletingLastPathComponent(), fallback: fallback) {
                try index.save(entries, to: $0)
            }
            if !cleanup.reconcile(
                entries, initial: initial?.entries, snapshotCount: snapshot.count, url: url,
                successful: write.error == nil && !write.fellBack)
            {
                reportCleanupFailure()
            }
            let result = SaveResult(
                url: url, fellBack: write.fellBack, error: write.error, metadata: metadata,
                outstanding: persistence.pendingCount, retainedBytes: persistence.pendingBytes)
            DispatchQueue.main.async { completion(result) }
        }
    }

    func copyFolder(
        from source: URL, to destination: URL, progress: Progress,
        completion: @escaping @MainActor (Result<Void, Error>) -> Void
    ) {
        queue.async {
            let fm = FileManager.default
            let names = ["history.json", "Recordings"]
            var created: [URL] = []
            let result: Result<Void, Error> = Result {
                for name in names
                where fm.fileExists(atPath: destination.appendingPathComponent(name).path) {
                    throw NSError(
                        domain: "LightTTS", code: 1,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "The selected folder already contains \(name). Choose an empty folder."
                        ])
                }
                do {
                    var items: [(URL, URL, Bool)] = []
                    for name in names {
                        let from = source.appendingPathComponent(name)
                        let to = destination.appendingPathComponent(name)
                        var directory: ObjCBool = false
                        guard fm.fileExists(atPath: from.path, isDirectory: &directory) else {
                            continue
                        }
                        items.append((from, to, directory.boolValue))
                        var enumerationError: Error?
                        if directory.boolValue,
                            let enumerator = fm.enumerator(
                                at: from, includingPropertiesForKeys: [.isDirectoryKey],
                                options: [],
                                errorHandler: { _, error in
                                    enumerationError = error
                                    return false
                                })
                        {
                            var pathComponents: [String] = []
                            for case let url as URL in enumerator {
                                pathComponents = Array(
                                    pathComponents.prefix(max(0, enumerator.level - 1)))
                                pathComponents.append(url.lastPathComponent)
                                let relative = pathComponents.joined(separator: "/")
                                let isDirectory =
                                    try url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory
                                    == true
                                items.append(
                                    (url, to.appendingPathComponent(relative), isDirectory))
                            }
                            if let error = enumerationError { throw error }
                        } else if directory.boolValue {
                            throw CocoaError(.fileReadUnknown)
                        }
                    }
                    progress.totalUnitCount = Int64(max(items.count, 1))
                    for (from, to, directory) in items {
                        if progress.isCancelled { throw CancellationError() }
                        if to.deletingLastPathComponent() == destination { created.append(to) }
                        if directory {
                            try fm.createDirectory(at: to, withIntermediateDirectories: false)
                        } else {
                            try fm.copyItem(at: from, to: to)
                        }
                        progress.completedUnitCount += 1
                    }
                    if progress.isCancelled { throw CancellationError() }
                } catch {
                    for url in created { try? fm.removeItem(at: url) }
                    throw error
                }
            }
            DispatchQueue.main.async { completion(result) }
        }
    }
}
