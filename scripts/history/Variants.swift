import Foundation
#if canImport(CryptoKit)
    import CryptoKit
#endif

struct Change {
    let entry: HistoryEntry
    let span: Range<Int>
}
final class Batch {
    let mode: String
    private var rows = [UUID: Change]()
    private var prior: Data?
    private var digest: Data?
    private var length = 0
    init(_ variant: String) { mode = variant }

    func encode(_ entries: [HistoryEntry], from file: URL) throws -> Data {
        let encoder = JSONEncoder()
        if mode == "stock" { return try encoder.encode(entries) }
        let original: Data?
        switch mode {
        case "memory": original = prior
        case "file":
            if let digest, let data = try? Data(contentsOf: file),
                data.count == length && hash(data) == digest
            {
                original = data
            } else {
                original = nil
            }
        default: original = nil
        }
        var next = [UUID: Change](minimumCapacity: entries.count)
        var data = Data()
        data.reserveCapacity(max(entries.count * 1024, length + 2048))
        data.append(0x5b)
        for entry in entries {
            if data.count > 1 { data.append(0x2c) }
            let start = data.count
            if let original, let row = rows[entry.id], same(entry, row.entry) {
                data.append(original[row.span])
            } else {
                try data.append(encoder.encode(entry))
            }
            if mode != "fresh" {
                next[entry.id] = Change(entry: entry, span: start..<data.count)
            }
        }
        data.append(0x5d)
        length = data.count
        rows = next
        if mode == "memory" { prior = data }
        if mode == "file" { digest = hash(data) }
        return data
    }
    func hash(_ value: Data) -> Data {
        #if canImport(CryptoKit)
            return Data(SHA256.hash(data: value))
        #else
            var h = Hasher()
            value.withUnsafeBytes { h.combine(bytes: $0) }
            var result = h.finalize()
            return withUnsafeBytes(of: &result) { Data($0) }
        #endif
    }
}

func same(_ a: HistoryEntry, _ b: HistoryEntry) -> Bool {
    func exact(_ a: String?, _ b: String?) -> Bool {
        if let a, let b {
            let match = a.utf8.withContiguousStorageIfAvailable { left in
                b.utf8.withContiguousStorageIfAvailable { right in
                    left.count == right.count
                        && (left.isEmpty || left.baseAddress == right.baseAddress
                            || memcmp(left.baseAddress!, right.baseAddress!, left.count) == 0)
                } ?? a.utf8.elementsEqual(b.utf8)
            }
            return match ?? a.utf8.elementsEqual(b.utf8)
        }
        return a == nil && b == nil
    }
    return a.id == b.id && a.date == b.date && exact(a.text, b.text) && exact(a.mode, b.mode)
        && exact(a.inputName, b.inputName) && exact(a.modelName, b.modelName)
        && exact(a.audioFile, b.audioFile) && a.recordingDuration == b.recordingDuration
        && a.processingDuration == b.processingDuration && a.waveform == b.waveform
        && a.segments == b.segments
}
