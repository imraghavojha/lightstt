#if os(macOS)
    import CommonCrypto
#elseif os(Linux)
    import SystemSHA
#else
    #error("History verification needs a platform SHA-256 implementation")
#endif
import Foundation
import LightTTSCore

/// Owned by HistoryArchive's serial queue. The existing JSON array remains
/// readable by older releases. Reuse unchanged rows only when both the value
/// and the digest of the containing page in the file match. No second copy of
/// the encoded library is kept in memory.
final class HistoryIndex {
    private typealias Digest = SIMD32<UInt8>

    private struct Page {
        let offset: Int
        let count: Int
        let digest: Digest
    }
    private var pages: [Page] = []

    private struct Row {
        let page: Int
        let index: Int
        let offset: Int
        let count: Int

        func matches(_ value: HistoryEntry, in snapshot: [HistoryEntry]) -> Bool {
            let entry = snapshot[index]
            // Swift String equality allows canonical equivalence. A second
            // transcription may differ in the exact UTF-8 the user received.
            func exact(_ lhs: String?, _ rhs: String?) -> Bool {
                guard let lhs, let rhs else { return lhs == nil && rhs == nil }
                let contiguous = lhs.utf8.withContiguousStorageIfAvailable { left in
                    rhs.utf8.withContiguousStorageIfAvailable { right in
                        left.count == right.count
                            && (left.isEmpty || left.baseAddress == right.baseAddress
                                || memcmp(left.baseAddress!, right.baseAddress!, left.count) == 0)
                    } ?? lhs.utf8.elementsEqual(rhs.utf8)
                }
                return contiguous ?? lhs.utf8.elementsEqual(rhs.utf8)
            }
            return entry == value && exact(entry.text, value.text)
                && exact(entry.modelName, value.modelName)
                && exact(entry.inputName, value.inputName)
                && exact(entry.mode, value.mode) && exact(entry.audioFile, value.audioFile)
        }
    }

    // Keep the immutable array alive via Swift copy-on-write. A dictionary
    // slot holds only the previous index, byte range and fixed-size digest.
    private var snapshot: [HistoryEntry] = []
    private var rows: [UUID: Row] = [:]
    private static let block = 64 * 1024

    private static func digest(_ input: UnsafeRawBufferPointer) -> Digest {
        precondition(input.count <= block)
        var value = Digest()
        withUnsafeMutableBytes(of: &value) { target in
            let output = target.bindMemory(to: UInt8.self).baseAddress!
            #if os(macOS)
                _ = CC_SHA256(input.baseAddress, CC_LONG(input.count), output)
            #elseif os(Linux)
                _ = SHA256(input.bindMemory(to: UInt8.self).baseAddress, input.count, output)
            #endif
        }
        return value
    }

    /// One bounded read-ahead buffer for adjacent rows. Short reads, a
    /// truncated file or external changes simply cost a fresh JSON encoding.
    private struct Reader {
        let fd: Int32
        private var current: Int?
        private var valid = false
        private var bytes = Data()
        init(url: URL, enabled: Bool) {
            fd = enabled ? open(url.path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK) : -1
        }

        mutating func append(_ row: Row, pages: [Page], to staging: inout Data) -> Bool {
            guard fd >= 0 else { return false }
            if current != row.page {
                current = row.page
                let page = pages[row.page]
                bytes.count = page.count
                let count = bytes.withUnsafeMutableBytes {
                    pread(fd, $0.baseAddress!, page.count, off_t(page.offset))
                }
                valid = count == page.count && bytes.withUnsafeBytes(digest) == page.digest
            }
            guard valid else { return false }
            bytes.withUnsafeBytes { buffer in
                let value = UnsafeRawBufferPointer(
                    rebasing: buffer[row.offset..<(row.offset + row.count)])
                staging.append(contentsOf: value)
            }
            return true
        }
    }

    private var original: URL?
    private var absentOnLoad: URL?

    func expectMissing(_ file: URL) {
        absentOnLoad = file
    }

    func preserveBeforeWriting(_ file: URL) {
        original = file
    }

    /// A reconnect or a switch to Application Support can expose an
    /// existing Library this launch has never read. Never silently replace
    /// that index and never resurrect a stale or intentionally deleted row.
    private func preserveExisting(_ file: URL, switching: Bool) throws -> Bool {
        let damaged = file == original
        guard damaged || switching || file == absentOnLoad else { return false }
        var info = stat()
        if lstat(file.path, &info) != 0 {
            if errno == ENOENT && !damaged { return false }
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        guard info.st_mode & S_IFMT == S_IFREG else { throw CocoaError(.fileWriteInvalidFileName) }
        let prefix = damaged ? "history-unreadable-" : "history-previous-"
        let backup = file.deletingLastPathComponent().appendingPathComponent(
            prefix + UUID().uuidString + ".json")
        try FileManager.default.copyItem(at: file, to: backup)
        return !damaged
    }

    @discardableResult
    func save(_ entries: [HistoryEntry], to file: URL, switching: Bool = false) throws -> Bool {
        var previous = false
        let encoder = JSONEncoder()
        var reader = Reader(url: file, enabled: !rows.isEmpty)
        defer { if reader.fd >= 0 { close(reader.fd) } }
        var nextPages = [Page]()
        var next = [UUID: Row](minimumCapacity: entries.count)
        // On any write failure, release old snapshots including deleted rows.
        var replaced = false
        defer {
            if !replaced {
                pages.removeAll()
                rows.removeAll()
                snapshot.removeAll()
            }
        }
        try HistoryPersistence.writeAtomically(to: file) { output in
            var staging = Data()
            staging.reserveCapacity(Self.block)
            var offset = 0
            func flush() throws {
                if !staging.isEmpty {
                    nextPages.append(
                        Page(
                            offset: offset, count: staging.count,
                            digest: staging.withUnsafeBytes(Self.digest)))
                }
                try output.write(contentsOf: staging)
                offset += staging.count
                staging.removeAll(keepingCapacity: true)
            }

            staging.append(0x5b)
            func punctuation(_ byte: UInt8) throws {
                if staging.count == Self.block { try flush() }
                staging.append(byte)
            }
            for (i, entry) in entries.enumerated() {
                if i > 0 { try punctuation(0x2c) }
                if let cached = rows[entry.id], cached.matches(entry, in: snapshot) {
                    if staging.count + cached.count > Self.block { try flush() }
                    if reader.append(cached, pages: pages, to: &staging) {
                        next[entry.id] = Row(
                            page: nextPages.count, index: i, offset: staging.count - cached.count,
                            count: cached.count)
                        continue
                    }
                }
                let encoded = try encoder.encode(entry)
                if staging.count + encoded.count > Self.block { try flush() }
                if encoded.count <= Self.block {
                    next[entry.id] = Row(
                        page: nextPages.count, index: i, offset: staging.count, count: encoded.count
                    )
                    staging.append(encoded)
                } else {
                    try output.write(contentsOf: encoded)
                    offset += encoded.count
                }
            }
            try punctuation(0x5d)
            try flush()
            previous = try preserveExisting(file, switching: switching)
        }
        if file == absentOnLoad { absentOnLoad = nil }
        if file == original { original = nil }
        replaced = true
        snapshot = entries
        pages = nextPages
        rows = next
        return previous
    }
}
