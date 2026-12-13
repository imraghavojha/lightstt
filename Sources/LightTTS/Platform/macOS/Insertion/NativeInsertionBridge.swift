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
        #if LIGHTTTS_EXERCISE
            if DeliveryStall.armed { return DeliveryStall.ticket() }
        #endif
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let receipt = ClipboardSession.shared.receipt()
        Diagnostics.shared.trace(.focusLookup, attempt: receipt.attempt)
        let task = Task.detached(priority: .userInitiated) {
            let result = FocusTarget.capture(frontPID: pid, receipt: receipt)
            Diagnostics.shared.trace(
                result.target != nil && !result.secure ? .focusAcquired : .focusMissing,
                attempt: receipt.attempt)
            return result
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
