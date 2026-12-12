import Foundation
import LightTTSRuntime

/// Library Copy is an independent publication. It supersedes a pending
/// restoration and follows the same transient and concealed type policy.
@MainActor
func writeTranscriptToClipboard(
    _ text: String, using session: ClipboardSession, defaults: UserDefaults = .standard
) throws {
    guard !text.isEmpty else { return }
    do {
        let allow = defaults.object(forKey: "clipboardHistory") as? Bool ?? true
        try session.write(text, allowClipboardHistory: allow)
    } catch {
        Diagnostics.shared.record(.clipboardConflict)
        throw error
    }
}
