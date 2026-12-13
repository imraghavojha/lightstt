import Foundation

/// Used from a serial queue; failed recordings remain available for the next save.
public final class HistoryPersistence {
    public typealias Writer = (_ data: Data, _ url: URL) throws -> Void
    private let writer: Writer
    private struct Pending {
        let bytes: Int
        let write: (URL) throws -> Void
    }
    private var pending: [String: Pending] = [:]
    public var pendingCount: Int { pending.count }
    public var pendingBytes: Int { pending.values.reduce(0) { $0 + $1.bytes } }

    public init(
        writer: @escaping Writer = { data, url in
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
        }
    ) {
        self.writer = writer
    }

    public func enqueueRecording(_ data: Data, named name: String) {
        pending[name] = Pending(bytes: data.count) { [writer] url in try writer(data, url) }
    }

    /// Retain the immutable source, including on failed writes. Each attempt
    /// stages in the destination directory so the final rename is atomic.
    public func enqueueRecording(
        named name: String, bytes: Int = 0, write: @escaping (FileHandle) throws -> Void
    ) {
        pending[name] = Pending(bytes: bytes) { url in
            try Self.writeAtomically(to: url, write)
        }
    }

    public static func writeAtomically(to url: URL, _ write: (FileHandle) throws -> Void) throws {
        let folder = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var path = folder.appendingPathComponent(".lighttts-XXXXXX").path.utf8CString
        let fd = path.withUnsafeMutableBufferPointer { mkstemp($0.baseAddress!) }
        guard fd >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        do {
            try write(file)
            try file.close()
            let status = path.withUnsafeBufferPointer { rename($0.baseAddress!, url.path) }
            guard status == 0 else {
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }
        } catch {
            try? file.close()
            _ = path.withUnsafeBufferPointer { unlink($0.baseAddress!) }
            throw error
        }
    }

    public func discardRecording(named name: String) { pending.removeValue(forKey: name) }

    public func save(_ history: Data, in folder: URL, fallback: URL?) -> (
        folder: URL, fellBack: Bool, error: Error?
    ) {
        save(in: folder, fallback: fallback) { try writer(history, $0) }
    }

    public func save(in folder: URL, fallback: URL?, index: (URL) throws -> Void) -> (
        folder: URL, fellBack: Bool, error: Error?
    ) {
        do {
            if fallback != nil && !FileManager.default.fileExists(atPath: folder.path) {
                throw CocoaError(.fileNoSuchFile)
            }
            try write(index, in: folder)
            return (folder, false, nil)
        } catch {
            guard let fallback, fallback != folder else { return (folder, false, error) }
            do {
                try write(index, in: fallback)
                return (fallback, true, nil)
            } catch {
                return (fallback, true, error)
            }
        }
    }

    private func write(_ index: (URL) throws -> Void, in folder: URL) throws {
        for (name, save) in pending {
            try save.write(
                folder.appendingPathComponent("Recordings", isDirectory: true)
                    .appendingPathComponent(name))
        }
        try index(folder.appendingPathComponent("history.json"))
        pending.removeAll()
    }
}
