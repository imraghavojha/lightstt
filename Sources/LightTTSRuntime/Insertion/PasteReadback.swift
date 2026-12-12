import Foundation

/// Offsets in Accessibility and NSText are UTF-16 code units. Never read a
/// document, or even a range, just because a key event was accepted. First
/// require both the expected change in length and the exact collapsed cursor.
public struct PasteReadback: Sendable, Equatable {
    let selection: NSRange
    let count: Int

    public init?(selection: NSRange, count: Int) {
        guard count >= 0, selection.location >= 0, selection.location != NSNotFound,
            selection.location <= count, selection.length >= 0,
            selection.length <= count - selection.location
        else { return nil }
        self.selection = selection
        self.count = count
    }

    public func observes(_ text: String, after: PasteReadback?, read: (NSRange) -> String?) -> Bool
    {
        guard let after, after.selection.length == 0, !text.isEmpty else { return false }
        let length = text.utf16.count
        let retained = count - selection.length
        guard length <= Int.max - retained, after.count == retained + length,
            after.selection.location == selection.location + length,
            let content = read(NSRange(location: selection.location, length: length))
        else { return false }
        return content.utf16.elementsEqual(text.utf16)
    }
}
