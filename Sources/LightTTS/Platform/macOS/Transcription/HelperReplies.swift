import Foundation

struct HelperReply: Decodable {
    let id: String
    let text: String?
    let error: String?
    let readUS: UInt64?
    let inferenceUS: UInt64?
    let warmUS: UInt64?
}

enum ReplyProtocolError: LocalizedError {
    case invalidEncoding, excessiveSize, invalidFields, missingText

    var errorDescription: String? {
        switch self {
        case .invalidEncoding: return "Speech engine reply is not valid UTF-8."
        case .excessiveSize: return "Speech engine reply is too large."
        case .invalidFields: return "Speech engine returned an invalid reply."
        case .missingText: return "Speech engine reply is missing text."
        }
    }
}

/// One private reply pipe per helper, accessed only on its request queue.
/// A malformed frame for this request fails the request. Only unrelated
/// frames may be ignored. Never log any part of a reply.
struct HelperReplies {
    private struct Header: Decodable { let id: String }
    private var bytes = Data()
    private var scanned = 0
    private var oversized = false
    private let limit = 16 * 1024 * 1024

    mutating func append(_ chunk: ArraySlice<UInt8>) {
        bytes.append(contentsOf: chunk)
    }

    /// Consume only complete frames. Retain a partial line for the next read
    /// and a coalesced reply for the next request. The transport reads at
    /// most 16 KiB per call and checks its deadline before reading again.
    mutating func next(id: String, expectsText: Bool) throws -> HelperReply? {
        while let line = try frame() {
            guard String(data: line, encoding: .utf8) != nil else {
                throw ReplyProtocolError.invalidEncoding
            }
            let decoder = JSONDecoder()
            guard let reply = try? decoder.decode(HelperReply.self, from: line) else {
                if (try? decoder.decode(Header.self, from: line))?.id == id {
                    throw ReplyProtocolError.invalidFields
                }
                continue
            }
            guard reply.id == id else { continue }
            if expectsText, reply.error == nil, reply.text == nil {
                throw ReplyProtocolError.missingText
            }
            return reply
        }
        return nil
    }

    private mutating func frame() throws -> Data? {
        let start = bytes.startIndex + scanned
        guard let newline = bytes[start...].firstIndex(of: 10) else {
            scanned = bytes.count
            if oversized || bytes.count > limit {
                bytes = Data()
                scanned = 0
                oversized = true
            }
            return nil
        }
        let line = bytes[..<newline]
        let tail = bytes[(newline + 1)...]
        // Do not pin a multi-megabyte transcript buffer between requests.
        if tail.isEmpty {
            bytes = Data()
        } else if line.count > 16 * 1024 {
            bytes = Data(tail)
        } else {
            bytes = tail
        }
        scanned = 0
        guard !oversized && line.count <= limit else {
            oversized = false
            throw ReplyProtocolError.excessiveSize
        }
        return line
    }
}
