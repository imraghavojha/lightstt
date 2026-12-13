#if canImport(LightTTSRuntime)
    import LightTTSRuntime
#endif

/// Owned exclusively by the serial audio session queue. Capture the take on
/// Start, before entering that queue. The OS may still be answering an earlier
/// Pause or Play when the next shortcut arrives.
final class PlaybackTrace {
    private let log: Diagnostics
    private var attempt: Diagnostics.Attempt?

    init(log: Diagnostics = .shared) { self.log = log }

    func begin(_ owner: Diagnostics.Attempt) { attempt = owner }

    func record(_ event: Diagnostics.Event) {
        guard let attempt else { return }
        log.record(event, attempt: attempt)
    }

    func permission(_ decision: PlayerPermission) {
        switch decision {
        case .allowed: break
        case .notRequested: record(.playerConsentNeeded)
        case .denied: record(.playerAccessDenied)
        case .unavailable: record(.playerAccessUnknown)
        }
    }
}
