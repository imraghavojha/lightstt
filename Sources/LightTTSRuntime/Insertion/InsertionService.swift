import Foundation

@MainActor
public final class InsertionService: InsertionServicing {
    private let focus: any FocusCapturing
    private let clipboard: any TranscriptClipboard
    private let options: () -> InsertionOptions
    private let accessibilityGranted: () -> Bool
    private let shiftHeld: () -> Bool

    public init(
        focus: any FocusCapturing, clipboard: any TranscriptClipboard,
        options: @escaping () -> InsertionOptions,
        accessibilityGranted: @escaping () -> Bool, shiftHeld: @escaping () -> Bool
    ) {
        self.focus = focus
        self.clipboard = clipboard
        self.options = options
        self.accessibilityGranted = accessibilityGranted
        self.shiftHeld = shiftHeld
    }

    public func captureAtStop() -> FocusTicket {
        let ticket = focus.captureAtStop()
        return FocusTicket(shiftHeldAtStop: shiftHeld(), receipt: ticket.receipt) {
            await ticket.result()
        }
    }

    public func deliver(
        _ text: String, to focus: FocusTicket, autoPaste: Bool,
        isCurrent: @escaping @MainActor () -> Bool
    ) async -> InsertionOutcome {
        guard isCurrent(), focus.receipt.beginAttempt() else {
            return InsertionOutcome(delivery: .skipped)
        }
        defer { focus.receipt.endAttempt() }
        func copy(warning: String? = nil) -> InsertionOutcome {
            guard focus.receipt.mayPublish() else {
                Diagnostics.shared.record(.clipboardConflict, attempt: focus.receipt.attempt)
                return InsertionOutcome(
                    delivery: .historyOnly,
                    warning: "Clipboard changed. Find the transcript in Library.")
            }
            do {
                try clipboard.write(
                    text, allowClipboardHistory: options().allowClipboardHistory, for: focus.receipt
                )
                focus.receipt.submit()
                Diagnostics.shared.trace(.postedCopy, attempt: focus.receipt.attempt)
                return InsertionOutcome(delivery: .copied, warning: warning)
            } catch {
                Diagnostics.shared.record(.clipboardConflict, attempt: focus.receipt.attempt)
                return InsertionOutcome(
                    delivery: .historyOnly,
                    warning: "Clipboard write failed. Find the transcript in Library.")
            }
        }
        await clipboard.prepareForDelivery()
        if !autoPaste {
            guard isCurrent() else { return InsertionOutcome(delivery: .skipped) }
            return copy()
        }

        let result = await focus.result()
        guard isCurrent() else { return InsertionOutcome(delivery: .skipped) }
        let settings = options()
        var warning: String?
        var copied = false
        if !accessibilityGranted() {
            warning =
                "Grant Accessibility to auto-paste. The transcription was copied to the clipboard."
        } else if case .secure = result.disposition {
            copied = true
        } else if case .unavailable = result.disposition {
            copied = true
        } else if let target = result.target {
            let send = settings.sendOnShift && focus.shiftHeldAtStop
            do {
                let started = try await Task.detached(priority: .userInitiated) {
                    guard await isCurrent() else { return false }
                    func current() -> Bool {
                        if Thread.isMainThread { return MainActor.assumeIsolated { isCurrent() } }
                        return DispatchQueue.main.sync { isCurrent() }
                    }
                    try target.paste(
                        text,
                        restoreClipboard: shouldRestoreClipboard(
                            disposition: result.disposition, preference: settings.restoreClipboard),
                        allowClipboardHistory: settings.allowClipboardHistory,
                        isCurrent: current)
                    if send {
                        try await target.sendReturn(
                            isCurrent: current
                        )
                    }
                    return true
                }.value
                guard started else { return InsertionOutcome(delivery: .skipped) }
            } catch FocusError.focusLostAfterPost {
                return InsertionOutcome(
                    delivery: .posted,
                    warning:
                        "Focus changed. Check the destination before pasting again. A copy is in Library."
                )
            } catch FocusError.destinationMoved {
                // The temporary clipboard will roll back. A permanent,
                // verified copy is already committed. Never publish twice.
                if focus.receipt.submitted { return InsertionOutcome(delivery: .copied) }
                return InsertionOutcome(
                    delivery: .historyOnly,
                    warning: "Focus changed before pasting. Find the transcript in Library.")
            } catch {
                if focus.receipt.submitted {
                    if send && isCurrent() {
                        Diagnostics.shared.record(.returnWithheld, attempt: focus.receipt.attempt)
                        return InsertionOutcome(
                            delivery: .posted,
                            warning:
                                "Return was withheld. Check the pasted text before sending. A copy is in Library."
                        )
                    }
                    return InsertionOutcome(delivery: .posted)
                }
                if let reason = error as? FocusError {
                    switch reason {
                    case .cancelled: return InsertionOutcome(delivery: .skipped)
                    case .clipboardUnavailable:
                        Diagnostics.shared.record(
                            .clipboardConflict, attempt: focus.receipt.attempt)
                        return InsertionOutcome(
                            delivery: .historyOnly,
                            warning: "Could not preserve clipboard. Find the transcript in Library."
                        )
                    case .superseded:
                        Diagnostics.shared.record(
                            .clipboardConflict, attempt: focus.receipt.attempt)
                        return InsertionOutcome(
                            delivery: .historyOnly,
                            warning: "Clipboard changed. Find the transcript in Library.")
                    case .secure, .changed, .clipboardChanged: copied = true
                    default: break
                    }
                }
                if !copied {
                    warning = "Could not auto-paste. The transcription was copied to the clipboard."
                }
            }
        } else {
            copied = true
        }

        guard isCurrent() else { return InsertionOutcome(delivery: .skipped) }
        if copied || warning != nil { return copy(warning: warning) }
        return InsertionOutcome(delivery: focus.receipt.submitted ? .posted : .delivered)
    }
}
