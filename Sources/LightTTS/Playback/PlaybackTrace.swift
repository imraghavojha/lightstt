#if canImport(LightTTSRuntime)
    import LightTTSRuntime
#endif

/// The session queue changes the attempt only between joined player batches.
/// Concurrent callbacks only read the attempt and append to the locked log.
/// Capture the take before entering the queue, since a late answer can
/// arrive after another shortcut.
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
