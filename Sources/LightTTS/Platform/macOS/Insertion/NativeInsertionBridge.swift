import AppKit
import ApplicationServices
import LightTTSRuntime

extension FocusTarget: TextTarget {}

@MainActor
struct NativeFocusCapture: FocusCapturing {
    static func copyTicket() -> FocusTicket {
        FocusTicket(receipt: FocusTarget.clipboardReceipt()) {
            FocusResult(target: nil, disposition: .unavailable)
        }
    }
    func captureAtStop() -> FocusTicket {
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let receipt = FocusTarget.clipboardReceipt()
        let task = Task.detached(priority: .userInitiated) {
            FocusTarget.capture(frontPID: pid, receipt: receipt)
        }
        return FocusTicket(receipt: receipt) {
            let capture = await task.value
            if capture.secure {
                return FocusResult(target: nil, disposition: .secure)
            }
            guard let target = capture.target else {
                return FocusResult(target: nil, disposition: .unavailable)
            }
            return FocusResult(target: target, disposition: target.stopDisposition)
        }
    }
}

@MainActor
struct NativeTranscriptClipboard: TranscriptClipboard {
    func write(_ text: String, allowClipboardHistory: Bool) throws {
        let item = transcriptPasteboardItem(text, allowClipboardHistory: allowClipboardHistory)
        let board = NSPasteboard.general
        board.clearContents()
        guard board.writeObjects([item]), board.string(forType: .string) == text else {
            throw FocusError.superseded
        }
        Diagnostics.shared.record(.clipboardVerified)
    }
}

@MainActor
func makeNativeInsertionService() -> InsertionService {
    InsertionService(
        focus: NativeFocusCapture(), clipboard: NativeTranscriptClipboard(),
        options: {
            let defaults = UserDefaults.standard
            return InsertionOptions(
                simulateTyping: false, sendOnShift: defaults.bool(forKey: "sendOnShift"),
                restoreClipboard: defaults.object(forKey: "restoreClipboard") as? Bool ?? true,
                allowClipboardHistory: defaults.object(forKey: "clipboardHistory") as? Bool ?? true)
        }, accessibilityGranted: { AXIsProcessTrusted() },
        shiftHeld: { CGEventSource.flagsState(.combinedSessionState).contains(.maskShift) })
}
