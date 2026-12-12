import Foundation

/// Owned by the serial archive queue. A row leaving memory is not proof
/// that the durable index has stopped referencing its recording.
struct RecordingCleanup {
    private var directory: URL?
    private var staged = Set<UUID>()
    private var committed = false

    static func recordingID(_ name: String) -> UUID? {
        guard name.utf8.count == 40,
            let id = UUID(uuidString: String(name.dropLast(4))),
            name == id.uuidString + ".wav"
        else { return nil }
        return id
    }

    mutating func stage(_ id: UUID, in directory: URL) {
        if self.directory != directory {
            self.directory = directory
            staged.removeAll()
        }
        staged.insert(id)
        committed = false
    }

    /// During startup, the incoming snapshot does not yet include the
    /// pre-existing rows. Delay unlinking until the last merged snapshot
    /// has been installed, in case a short-lived take is deleted meanwhile.
    mutating func reconcile(
        _ rows: [HistoryEntry], initial: [HistoryEntry]?, snapshotCount: Int, url: URL,
        successful: Bool
    ) -> Bool {
        let overflow = initial.map { $0.count + snapshotCount > 500 } ?? false
        guard overflow || !staged.isEmpty else { return true }
        let folder = url.deletingLastPathComponent().appendingPathComponent(
            "Recordings", isDirectory: true)
        if overflow, let initial {
            for row in initial {
                if let file = row.audioFile, Self.recordingID(file) == row.id {
                    stage(row.id, in: folder)
                }
            }
        }
        // A fallback index in a different folder cannot authorize removal.
        committed = successful && directory == folder
        guard committed else { return true }
        for row in rows { staged.remove(row.id) }
        return initial != nil || finish()
    }

    /// Never recursively remove a path that happens to have a recording
    /// name. Keep failures for retry after the next successful save.
    mutating func finish() -> Bool {
        guard committed, !staged.isEmpty, let directory else { return true }
        committed = false
        let fd = open(directory.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard fd >= 0 else {
            if errno != ENOENT { return false }
            staged.removeAll()
            return true
        }
        defer { close(fd) }
        staged = staged.filter { id in
            let file = id.uuidString + ".wav"
            return unlinkat(fd, file, 0) != 0 && errno != ENOENT
        }
        return staged.isEmpty
    }
}
