#if canImport(CryptoKit)
    import CryptoKit
#elseif os(Linux)
    import SystemSHA
#endif
import Foundation
import LightTTSCore

/// Owned by HistoryArchive's serial queue. The existing JSON array remains
/// readable by older releases. Reuse unchanged rows only when both the value
/// and a digest of the containing block in the old file match. No second copy of
/// the encoded library is kept in memory.
final class HistoryIndex {
    private struct Row {
        let entry: HistoryEntry
        let offset: Int
        let count: Int
        let block: Int

        func matches(_ value: HistoryEntry) -> Bool {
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

    private struct Block {
        let offset: Int
        let count: Int
        let digest: Data
    }
    private var blocks: [Block] = []
    private var rows: [UUID: Row] = [:]
    private static let block = 64 * 1024

    private static func digest(_ bytes: Data) -> Data {
        #if canImport(CryptoKit)
            return Data(SHA256.hash(data: bytes))
        #elseif os(Linux)
            var hash = [UInt8](repeating: 0, count: Int(SHA256_DIGEST_LENGTH))
            _ = bytes.withUnsafeBytes {
                SHA256($0.baseAddress?.assumingMemoryBound(to: UInt8.self), bytes.count, &hash)
            }
            return Data(hash)
        #endif
    }

    /// The writer never splits a reusable row between blocks. Authenticate
    /// each previous block on first access, then copy contiguous row bytes
    /// from that same bounded buffer. Do not map a file that can be truncated.
    private struct Reader {
        let fd: Int32
        private let blocks: [Block]
        private var cached: Int?
        private var bytes = Data()

        init(url: URL, blocks: [Block]) {
            self.blocks = blocks
            fd =
                blocks.isEmpty ? -1 : open(url.path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK)
        }

        mutating func append(_ row: Row, to output: inout Data) -> Bool {
            guard fd >= 0 else { return false }
            if cached != row.block {
                let block = blocks[row.block]
                bytes.count = block.count
                let count = bytes.withUnsafeMutableBytes {
                    pread(fd, $0.baseAddress!, block.count, off_t(block.offset))
                }
                cached = row.block
                if count != block.count || digest(bytes) != block.digest {
                    bytes.removeAll(keepingCapacity: true)
                }
            }
            guard row.offset + row.count <= bytes.count else { return false }
            bytes.withUnsafeBytes { input in
                output.append(
                    input.baseAddress!.advanced(by: row.offset).assumingMemoryBound(to: UInt8.self),
                    count: row.count)
            }
            return true
        }
    }

    private var original: URL?

    func preserveBeforeWriting(_ file: URL) {
        original = file
    }

    private func protectUnreadableFile(at file: URL) throws {
        guard original == file else { return }
        let backup = file.deletingLastPathComponent().appendingPathComponent(
            "history-unreadable-\(UUID().uuidString).json")
        // A failed copy must fail the save. The only known version of the
        // existing index must never be truncated or overwritten in place.
        try FileManager.default.copyItem(at: file, to: backup)
        original = nil
    }

    func save(_ entries: [HistoryEntry], to file: URL) throws {
        try protectUnreadableFile(at: file)
        let encoder = JSONEncoder()
        var reader = Reader(url: file, blocks: blocks)
        var pieces = [Block]()
        defer { if reader.fd >= 0 { close(reader.fd) } }
        var next = [UUID: Row](minimumCapacity: entries.count)
        // On any write failure, release old snapshots including deleted rows.
        var replaced = false
        defer {
            if !replaced {
                rows.removeAll()
                blocks.removeAll()
            }
        }
        try HistoryPersistence.writeAtomically(to: file) { output in
            var staging = Data()
            staging.reserveCapacity(Self.block)
            var offset = 0
            func flush() throws {
                guard !staging.isEmpty else { return }
                try output.write(contentsOf: staging)
                pieces.append(
                    Block(offset: offset, count: staging.count, digest: Self.digest(staging)))
                offset += staging.count
                staging.removeAll(keepingCapacity: true)
            }

            staging.append(0x5b)
            for (i, entry) in entries.enumerated() {
                if staging.count == Self.block { try flush() }
                if i > 0 { staging.append(0x2c) }
                if let previous = rows[entry.id], previous.matches(entry) {
                    if staging.count + previous.count > Self.block { try flush() }
                    let start = staging.count
                    if reader.append(previous, to: &staging) {
                        next[entry.id] = Row(
                            entry: entry, offset: start, count: previous.count, block: pieces.count)
                        continue
                    }
                }
                let encoded = try encoder.encode(entry)
                if staging.count + encoded.count > Self.block { try flush() }
                if encoded.count >= Self.block {
                    try output.write(contentsOf: encoded)
                    offset += encoded.count
                } else {
                    next[entry.id] = Row(
                        entry: entry, offset: staging.count, count: encoded.count,
                        block: pieces.count)
                    staging.append(encoded)
                }
            }
            if staging.count == Self.block { try flush() }
            staging.append(0x5d)
            try flush()
        }
        replaced = true
        blocks = pieces
        rows = next
    }
}
