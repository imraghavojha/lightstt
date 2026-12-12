import Foundation
import LightTTSCore
import LightTTSRuntime

struct HistoryEntry: Codable, Identifiable {
    var id = UUID()
    var text: String
    let date: Date
    var audioFile: String? = nil
    var inputName: String? = nil
    var modelName: String? = nil
    var recordingDuration: Double? = nil
    var processingDuration: Double? = nil
    var mode: String? = nil
    var segments: [RecordingSegment]? = nil
    var waveform: [Float]? = nil
}

/// The serial queue owns recordings, migration, retries and the metadata needed
/// by snapshots queued before the main actor received their preparation results.
final class HistoryArchive: @unchecked Sendable {
    struct Recording {
        let id: UUID
        let file: String
        let samples: [Float]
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
    private let persistence = HistoryPersistence()
    private var pending: [UUID: Metadata] = [:]

    func flush() async {
        await withCheckedContinuation { continuation in
            // Observe the main-actor completions as well as the I/O barrier.
            queue.async { DispatchQueue.main.async { continuation.resume() } }
        }
    }

    func delete(_ names: [String], in directory: URL) {
        queue.async { [self] in
            for name in names {
                persistence.discardRecording(named: name)
                if let id = UUID(uuidString: String(name.dropLast(4))) {
                    pending.removeValue(forKey: id)
                }
                try? FileManager.default.removeItem(at: directory.appendingPathComponent(name))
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
                    segments: AudioProcessing.speechSegments(recording.samples),
                    waveform: AudioProcessing.waveform(recording.samples))
                persistence.enqueueRecording(
                    named: recording.file,
                    bytes: recording.samples.count * MemoryLayout<Float>.stride
                ) { file in
                    try RecordingWAV.write(recording.samples, to: file)
                }
            }

            var entries = snapshot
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
            let result: SaveResult
            let metadata = recording.flatMap { pending[$0.id] }
            do {
                let data = try JSONEncoder().encode(entries)
                let write = persistence.save(
                    data, in: url.deletingLastPathComponent(), fallback: fallback)
                result = SaveResult(
                    url: url, fellBack: write.fellBack, error: write.error, metadata: metadata,
                    outstanding: persistence.pendingCount, retainedBytes: persistence.pendingBytes)
            } catch {
                result = SaveResult(
                    url: url, fellBack: false, error: error, metadata: metadata,
                    outstanding: persistence.pendingCount, retainedBytes: persistence.pendingBytes)
            }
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
