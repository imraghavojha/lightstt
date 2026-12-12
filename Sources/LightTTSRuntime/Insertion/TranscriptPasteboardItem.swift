import AppKit

/// Preserve the public builder without ever returning unmarked private text.
/// A publisher must use the checked builder before changing its pasteboard.
public func transcriptPasteboardItem(_ text: String, allowClipboardHistory: Bool)
    -> NSPasteboardItem
{
    (try? preparedTranscriptItem(text, allowClipboardHistory: allowClipboardHistory))
        ?? NSPasteboardItem()
}

/// Validate the text and both privacy markers on the detached item. A missing
/// representation cannot be repaired after a clipboard manager has read it.
public func preparedTranscriptItem(_ text: String, allowClipboardHistory: Bool) throws
    -> NSPasteboardItem
{
    let item = NSPasteboardItem()
    guard item.setString(text, forType: .string) else { throw FocusError.clipboardUnavailable }
    if !allowClipboardHistory {
        guard
            item.setData(
                Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.TransientType")),
            item.setData(
                Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType"))
        else { throw FocusError.clipboardUnavailable }
    }
    return item
}
