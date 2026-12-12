import ApplicationServices
import Carbon.HIToolbox
import Foundation
import LightTTSRuntime

/// Best-effort evidence for one paste. No input text, surrounding text, cursor
/// positions or element identifiers are attached to a diagnostic event.
enum AccessibilityReadback {
    private static func knownSubrole(_ field: Any) -> Bool {
        if field is String { return true }
        guard CFGetTypeID(field as CFTypeRef) == AXValueGetTypeID() else { return false }
        let value = field as! AXValue
        var error = AXError.success
        return AXValueGetType(value) == .axError && AXValueGetValue(value, .axError, &error)
            && (error == .attributeUnsupported || error == .noValue)
    }
    static func snapshot(_ element: AXUIElement) -> PasteReadback? {
        guard !IsSecureEventInputEnabled(),
            AXUIElementSetMessagingTimeout(element, 0.06) == .success
        else { return nil }
        let keys = [
            kAXRoleAttribute, kAXSubroleAttribute,
            kAXSelectedTextRangeAttribute, kAXNumberOfCharactersAttribute,
        ]
        var result: CFArray?
        guard
            AXUIElementCopyMultipleAttributeValues(
                element, keys as CFArray,
                AXCopyMultipleAttributeOptions(rawValue: 0), &result) == .success,
            let fields = result as? [Any], fields.count == keys.count,
            let role = fields[0] as? String, knownSubrole(fields[1]),
            case .editable = focusDisposition(
                role: role, subrole: fields[1] as? String, secureInput: IsSecureEventInputEnabled()),
            CFGetTypeID(fields[2] as CFTypeRef) == AXValueGetTypeID(),
            let count = fields[3] as? Int
        else { return nil }
        let value = fields[2] as! AXValue
        var range = CFRange()
        guard AXValueGetType(value) == .cfRange,
            AXValueGetValue(value, .cfRange, &range)
        else { return nil }
        return PasteReadback(
            selection: NSRange(location: range.location, length: range.length), count: count)
    }

    static func check(
        before: PasteReadback, after: PasteReadback?, text: String, element: AXUIElement,
        ticket: PasteObservation
    ) -> PasteObservation.Result {
        var received = false
        let matches = before.observes(text, after: after) { slice in
            var range = CFRange(location: slice.location, length: slice.length)
            var content: CFTypeRef?
            guard ticket.current, !IsSecureEventInputEnabled(),
                let value = AXValueCreate(.cfRange, &range),
                AXUIElementCopyParameterizedAttributeValue(
                    element, kAXStringForRangeParameterizedAttribute as CFString, value, &content
                ) == .success
            else { return nil }
            received = true
            return content as? String
        }
        if matches { return .observed }
        // Never re-read content that already failed the exact comparison.
        return received || IsSecureEventInputEnabled() ? .rejected : .pending
    }
}
