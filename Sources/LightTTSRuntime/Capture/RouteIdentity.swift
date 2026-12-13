/// A Core Audio object number is only meaningful for the current attachment. A newly
/// connected device may inherit it. Never expose the UID in diagnostics or history.
public struct RouteIdentity: Sendable, Equatable {
    public let device: UInt32
    public let followsDefault: Bool
    private let uid: String
    public var traceAlias: Diagnostics.Alias { .init(uid) }

    public init?(selection: String, device: UInt32, uid: String?) {
        guard device != 0, let uid, !uid.isEmpty, selection.isEmpty || selection == uid else {
            return nil
        }
        self.device = device
        self.uid = uid
        followsDefault = selection.isEmpty
    }

    /// Use the same disambiguated name as the picker without exposing
    /// the device UID to display code, history or diagnostic logs.
    public func description(in inventory: InputInventory?, fallback: String) -> String {
        inventory?.label(for: uid, fallback: fallback) ?? fallback
    }

    public func matches(
        active: UInt32?, uid: String?, alive: Bool, hasInput: Bool, systemDefault: UInt32?
    ) -> Bool {
        InputHealth.verified(expected: device, actual: active) && self.uid == uid
            && alive && hasInput && (!followsDefault || systemDefault == device)
    }
}
