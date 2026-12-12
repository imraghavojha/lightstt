import Foundation

final class Streams {
    struct Part {
        let value: HistoryEntry
        let offset: Int
        let count: Int
        let bytes: Data
    }
    private var rows = [UUID: Part]()
    func save(_ list: [HistoryEntry], file: URL, batch: Batch) throws {
        let mode = batch.mode
        if ["stock", "memory", "file", "fresh"].contains(mode) {
            try batch.encode(list, from: file).write(to: file, options: .atomic)
            return
        }
        let encoder = JSONEncoder()
        var next = [UUID: Part](minimumCapacity: list.count)
        let previous = mode == "verify" ? try? FileHandle(forReadingFrom: file) : nil
        defer { try? previous?.close() }
        var path = file.deletingLastPathComponent().appendingPathComponent("history-XXXXXX").path
            .utf8CString
        let dest = path.withUnsafeMutableBufferPointer { mkstemp($0.baseAddress!) }
        guard dest != -1 else { throw POSIXError(.EIO) }
        let output = FileHandle(fileDescriptor: dest, closeOnDealloc: true)
        var staging = Data()
        staging.reserveCapacity(64 * 1024)
        var offset = 0
        func flush() throws {
            if !staging.isEmpty {
                try output.write(contentsOf: staging)
                offset += staging.count
                staging.removeAll(keepingCapacity: true)
            }
        }
        do {
            staging.append(0x5b)
            for (i, row) in list.enumerated() {
                if i > 0 { staging.append(0x2c) }
                let start = offset + staging.count
                func lookup() -> Data? {
                    guard let old = rows[row.id], same(row, old.value) else { return nil }
                    if mode == "verify" {
                        guard let previous else { return nil }
                        var data = Data(count: old.count)
                        guard
                            data.withUnsafeMutableBytes({
                                pread(
                                    previous.fileDescriptor, $0.baseAddress!, old.count,
                                    off_t(old.offset))
                            }) == old.count, batch.hash(data) == old.bytes
                        else { return nil }
                        return data
                    }
                    #if canImport(Darwin)
                        if mode == "compressed" && old.count > 2048 {
                            return try? (old.bytes as NSData).decompressed(using: .lz4) as Data
                        }
                    #endif
                    return old.bytes
                }
                let encoded: Data
                if let hit = lookup() {
                    encoded = hit
                    if let prior = rows[row.id] {
                        next[row.id] = Part(
                            value: row, offset: start, count: prior.count, bytes: prior.bytes)
                    }
                } else {
                    encoded = try encoder.encode(row)
                    var storage: Data?
                    if mode == "verify" {
                        storage = batch.hash(encoded)
                    } else if encoded.count <= 2048 && mode != "stream" {
                        storage = encoded
                    }
                    #if canImport(Darwin)
                        if storage == nil && mode == "compressed" && encoded.count <= 65536 {
                            let data = try (encoded as NSData).compressed(using: .lz4) as Data
                            if data.count <= 2048 { storage = data }
                        }
                    #endif
                    if let storage {
                        next[row.id] = Part(
                            value: row, offset: start, count: encoded.count, bytes: storage)
                    }
                }
                if staging.count + encoded.count > 65536 { try flush() }
                if encoded.count >= 65536 {
                    try output.write(contentsOf: encoded)
                    offset += encoded.count
                } else {
                    staging.append(encoded)
                }
            }
            staging.append(0x5d)
            try flush()
            try output.close()
            guard path.withUnsafeBufferPointer({ rename($0.baseAddress!, file.path) }) == 0 else {
                throw POSIXError(.EIO)
            }
            rows = next
        } catch {
            try? output.close()
            _ = path.withUnsafeBufferPointer { unlink($0.baseAddress!) }
            throw error
        }
    }
}
