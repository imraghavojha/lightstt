import AppKit

@MainActor
enum UnsavedHistoryAlert {
    static func ask() -> HistoryLibrary.UnsavedDecision {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "LightTTS couldn’t save changes to Library."
        alert.informativeText =
            "Reconnect the drive or free up space, then retry. Quitting without saving can lose recordings, transcripts, and changes to Library."
        alert.addButton(withTitle: "Retry Saving")
        alert.addButton(withTitle: "Cancel Quit").keyEquivalent = "\u{1b}"
        alert.addButton(withTitle: "Quit Without Saving").hasDestructiveAction = true
        alert.window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        NSApp.activate(ignoringOtherApps: true)
        switch alert.runModal() {
        case .alertFirstButtonReturn: return .retry
        case .alertThirdButtonReturn: return .discard
        default: return .stay
        }
    }
}
