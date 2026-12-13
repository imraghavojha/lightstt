import Foundation

@main
enum Replies {
    static let text = "a\u{301} in 👩🏽‍💻\n字"
    static let request = "wanted"

    static func main() throws {
        // A reply can end at any byte, including inside a grapheme or
        // escape. A valid frame can also share a read with a broken one.
        var source = HelperReplies()
        let prefix = Array("{}\n{\"id\":\"stale\",\"text\":\"no\"}\n".utf8)
        let correct = Array(#"{"id":"wanted","text":"a\u0301 in 👩🏽‍💻\n字"}"#.utf8) + [10]
        let tail = Array(#"{"id":"wanted","text":""}"#.utf8) + [10]
        for frame in ["{}", #"{"id":"x","text":null}"#, #"{"id":"x","text":5}"#] {
            source.append(Array((frame + "\n").utf8)[...])
            let none = try source.next(id: request, expectsText: true)
            precondition(none == nil)
        }

        var trials = 0
        var state: UInt64 = 73
        func pick(_ max: Int) -> Int {
            state = state &* 6364136223846793005 &+ 1
            return Int(state >> 32) % max
        }
        let messages = prefix + correct
        for i in 0..<100_000 {
            var offset = 0
            var result: HelperReply?
            while offset < messages.count {
                let n = min(messages.count - offset, 1 + pick(i % 5 == 0 ? 8 : 124))
                source.append(messages[offset..<(offset + n)])
                offset += n
                result = try source.next(id: request, expectsText: true)
                precondition((result == nil) == (offset != messages.count))
            }
            precondition(result?.text?.utf8.elementsEqual(text.utf8) == true)
            trials += 1
        }
        var rejected = 0
        let faults: [([UInt8], ReplyProtocolError)] = [
            (Array(#"{"id":"wanted"}"#.utf8), .missingText),
            (Array(#"{"id":"wanted","text":null}"#.utf8), .missingText),
            (Array(#"{"id":"wanted","text":{}}"#.utf8), .invalidFields),
            (Array(#"{"id":"wanted","error":true}"#.utf8), .invalidFields),
            ([255], .invalidEncoding),
        ]
        for (line, expected) in faults {
            for split in 0...line.count {
                source.append(line[..<split])
                let partial = try source.next(id: request, expectsText: true)
                precondition(partial == nil)
                source.append((Array(line[split...]) + [10] + tail)[...])
                do {
                    _ = try source.next(id: request, expectsText: true)
                    preconditionFailure("accepted broken matching reply")
                } catch let error as ReplyProtocolError {
                    precondition(error == expected)
                    rejected += 1
                }
                let silent = try source.next(id: request, expectsText: true)
                precondition(silent?.text == "")
            }
        }
        let warm = Array("{\"id\":\"wanted\"}\n".utf8)
        let failed = Array("{\"id\":\"wanted\",\"error\":\"retry\"}\n".utf8)
        source.append((warm + failed)[...])
        let ok = try source.next(id: request, expectsText: false)
        let error = try source.next(id: request, expectsText: true)
        precondition(ok?.id == request && ok?.error == nil)
        precondition(error?.error == "retry")
        let block = [UInt8](repeating: 96, count: 16_384)
        for _ in 0..<1026 {
            source.append(block[...])
            let nothing = try source.next(id: request, expectsText: true)
            precondition(nothing == nil)
        }
        source.append(([10] + correct)[...])
        do {
            _ = try source.next(id: request, expectsText: true)
            preconditionFailure("accepted oversized frame")
        } catch ReplyProtocolError.excessiveSize { rejected += 1 }
        let after = try source.next(id: request, expectsText: true)
        let duplicate = try source.next(id: request, expectsText: true)
        precondition(after?.text?.utf8.elementsEqual(text.utf8) == true && duplicate == nil)
        print("PASS", trials, "fragment patterns and", rejected, "faults with next-frame recovery")
    }
}
