import Foundation

func checkReadback() {
    let text = "A🙂\ne\u{301}"
    let before = PasteReadback(selection: .init(location: 12, length: 2), count: 17)!
    let offset = 12 + text.utf16.count
    let length = 15 + text.utf16.count
    let correct = PasteReadback(selection: .init(location: offset, length: 0), count: length)!
    var reads = 0
    for after in [
        nil,
        PasteReadback(selection: .init(location: offset - 1, length: 0), count: length),
        PasteReadback(selection: .init(location: offset, length: 0), count: length + 1),
        PasteReadback(selection: .init(location: offset, length: 1), count: length),
    ] {
        let seen = before.observes(text, after: after) { _ in
            reads += 1
            return text
        }
        precondition(!seen && reads == 0, "read outside the posted range")
    }
    for content in [nil, "A🙂\né", String(text.dropLast()), text + " ", text] as [String?] {
        let seen = before.observes(text, after: correct) { range in
            precondition(range == NSRange(location: 12, length: text.utf16.count))
            reads += 1
            return content
        }
        precondition(seen == (reads == 5), "false paste confirmation")
    }
    precondition(
        PasteReadback(selection: .init(location: Int.max, length: 0), count: Int.max) == nil)
    precondition(PasteReadback(selection: .init(location: 3, length: Int.max), count: 7) == nil)
    precondition(PasteReadback(selection: .init(location: -1, length: 0), count: 7) == nil)
    let huge = PasteReadback(selection: .init(location: Int.max - 1, length: 0), count: Int.max)!
    precondition(!huge.observes(text, after: correct) { _ in fatalError("unbounded range") })
    print("PASS paste confirmation requires exact range and content")
}
