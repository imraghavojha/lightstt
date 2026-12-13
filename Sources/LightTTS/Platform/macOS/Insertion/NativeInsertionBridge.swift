import AppKit
import ApplicationServices
import LightTTSRuntime

extension FocusTarget: TextTarget {}

@MainActor
struct NativeFocusCapture: FocusCapturing {
    static func copyTicket() -> FocusTicket {
        FocusTicket(receipt: ClipboardSession.shared.receipt()) {
            FocusResult(target: nil, disposition: .unavailable)
        }
    }
    func captureAtStop() -> FocusTicket {
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let receipt = ClipboardSession.shared.receipt()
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
func makeNativeInsertionService() -> InsertionService {
    InsertionService(
        focus: NativeFocusCapture(), clipboard: ClipboardSession.shared,
        options: {
            let defaults = UserDefaults.standard
            return InsertionOptions(
                simulateTyping: false, sendOnShift: defaults.bool(forKey: "sendOnShift"),
                restoreClipboard: defaults.object(forKey: "restoreClipboard") as? Bool ?? true,
                allowClipboardHistory: defaults.object(forKey: "clipboardHistory") as? Bool ?? true)
        }, accessibilityGranted: { AXIsProcessTrusted() },
        shiftHeld: { CGEventSource.flagsState(.combinedSessionState).contains(.maskShift) })
}
