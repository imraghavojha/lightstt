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
        let preservedPrevious: Bool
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
    // A queued save can still name the unavailable volume while the main
    // actor is processing the first fallback. Pin the serial writer until
    // the caller acknowledges that switch, even if the volume reappears.
    private var redirect: (requested: URL, active: URL)?

    func beginLoading(from url: URL, read: @escaping (URL) throws -> [HistoryEntry]) {
        queue.async { [self] in
            do {
                initial = Initial(entries: try read(url), unreadable: false)
            } catch CocoaError.fileReadNoSuchFile {
                index.expectMissing(url)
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
            let requested = url.deletingLastPathComponent()
            if let pinned = redirect,
                pinned.requested.path != requested.path || pinned.active.path != fallback?.path
            {
                redirect = nil
            }
            let target = redirect?.active ?? requested
            var preserved = false
            let write = persistence.save(in: target, fallback: redirect == nil ? fallback : nil) {
                preserved = try index.save(
                    entries, to: $0,
                    switching: fallback != nil && redirect == nil && $0.path != url.path)
            }
            if write.fellBack && write.error == nil {
                redirect = (requested, write.folder)
            }
            let redirected = write.fellBack || redirect != nil
            if !cleanup.reconcile(
                entries, initial: initial?.entries, snapshotCount: snapshot.count, url: url,
                successful: write.error == nil && !redirected)
            {
                reportCleanupFailure()
            }
            let result = SaveResult(
                url: url, fellBack: redirected, preservedPrevious: preserved, error: write.error,
                metadata: metadata,
                outstanding: persistence.pendingCount, retainedBytes: persistence.pendingBytes)
            DispatchQueue.main.async { completion(result) }
        }
    }

    func copyFolder(
        from source: URL, to destination: URL, progress: Progress,
        completion: @escaping @MainActor (Result<Void, Error>) -> Void
    ) {
        queue.async {
            let result = Result {
                try HistoryFolderCopy(source: source, destination: destination, progress: progress)
                    .run()
            }
            DispatchQueue.main.async { completion(result) }
        }
    }
}
