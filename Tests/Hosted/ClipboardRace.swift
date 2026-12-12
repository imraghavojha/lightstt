import AppKit
import LightTTSRuntime

@main @MainActor enum ClipboardRace {
    private static var mode = 0
    private static var written: Int?
    private static var userCount: Int?
    private static let text = "A 🌍 é."
    private static let other = "B."
    private static let original = "A."
    private static let extra = NSPasteboard.PasteboardType("test.additional")
    static func interrupt(_ board: NSPasteboard) {
        precondition(written == nil)
        written = board.changeCount
        guard mode != 0 && mode < 5 else { return }
        let user = mode == 1 ? other : text
        board.clearContents()
        switch mode {
        case 3:
            precondition(board.setString(user, forType: .string))
        case 4:
            let item = NSPasteboardItem()
            precondition(item.setString(user, forType: .string))
            precondition(item.setData(Data([3, 7]), forType: extra))
            precondition(board.writeObjects([item]))
        default:
            precondition(
                board.writeObjects([transcriptPasteboardItem(user, allowClipboardHistory: true)]))
        }
        userCount = board.changeCount
    }
    static func read(_ board: NSPasteboard) -> String? {
        let value = board.string(forType: .string)
        if mode == 5 { return nil }
        if mode == 6 { return other }
        return value
    }

    // The publisher still owns the board, but the readback is unavailable
    // or differs. Cover both initial and inherited snapshots on both boards.
    static func checkRejected(_ board: NSPasteboard) async throws -> Int {
        let target = ClipboardSession(board: board, delay: 200_000_000)
        var total = 0
        for failure in [5, 6] {
            for pending in [false, true] {
                for conceal in [false, true] {
                    board.clearContents()
                    let item = NSPasteboardItem()
                    precondition(item.setString(original, forType: .string))
                    precondition(item.setData(Data([6, 8]), forType: extra))
                    precondition(board.writeObjects([item]))
                    if pending {
                        mode = 0
                        written = nil
                        try target.publish(
                            "earlier", allowClipboardHistory: true,
                            capture: ClipboardSession.capture(board, restore: true))
                    }
                    written = nil
                    mode = failure
                    let ticket = target.receipt()
                    do {
                        try target.publish(
                            text, allowClipboardHistory: !conceal,
                            capture: ClipboardSession.capture(board, restore: true), receipt: ticket
                        )
                        preconditionFailure("accepted an unverified write")
                    } catch FocusError.superseded {}
                    await target.finish()
                    precondition(!ticket.submitted && board.string(forType: .string) == original)
                    precondition(board.data(forType: extra) == Data([6, 8]))
                    written = nil
                    mode = 0
                    try target.write("next", allowClipboardHistory: true)
                    precondition(board.string(forType: .string) == "next")
                    total += 1
                }
            }
        }
        return total
    }

    static func checkRestart(_ board: NSPasteboard, restore: Bool) async throws {
        let target = ClipboardSession(board: board, delay: 50_000_000)
        board.clearContents()
        precondition(board.setString(original, forType: .string))
        mode = 0
        written = nil
        let posted = target.receipt()
        try target.publish(
            text, allowClipboardHistory: false,
            capture: ClipboardSession.capture(board, restore: restore), receipt: posted)
        let observation = PasteObservation(duration: .seconds(3)) { _ in }
        posted.submit(observing: observation)
        var ready = 0
        var writers = [Task<Bool, Never>]()
        for _ in 0..<32 {
            writers.last?.cancel()
            writers.append(
                Task { @MainActor in
                    ready += 1
                    await target.prepareForDelivery()
                    return !posted.awaitingPaste
                })
        }
        while ready < writers.count { await Task.yield() }
        precondition(board.string(forType: .string) == text)
        observation.observe { _ in .observed }
        for writer in writers {
            let safe = await writer.value
            precondition(safe)
        }
        written = nil
        try target.publish(
            other, allowClipboardHistory: false,
            capture: ClipboardSession.capture(board, restore: restore))
        await target.finish()
        precondition(board.string(forType: .string) == (restore ? original : other))
    }
    static func main() async throws {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        let unique = NSPasteboard.withUniqueName()
        defer { unique.releaseGlobally() }
        var bad = 0
        var cases = 0
        for board in [unique, .general] {
            let target = ClipboardSession(board: board, delay: 25_000_000)
            for trial in 0..<5 {
                for privacy in [false, true] {
                    for restore in [true, false] {
                        for current in 0...4 {
                            cases += 1
                            mode = current
                            userCount = nil
                            written = nil
                            board.clearContents()
                            precondition(board.setString(original, forType: .string))
                            let receipt = target.receipt()
                            let snapshot = try ClipboardSession.capture(board, restore: restore)
                            let initial = board.changeCount
                            var success = false
                            do {
                                _ = try target.publish(
                                    text, allowClipboardHistory: !privacy, capture: snapshot,
                                    receipt: receipt)
                                success = true
                            } catch FocusError.superseded {}
                            let post = board.changeCount
                            await target.finish()
                            let expected =
                                mode == 0 && restore ? original : (mode == 1 ? other : text)
                            let content =
                                board.string(forType: .string)?.utf8.elementsEqual(expected.utf8)
                                ?? false
                            let metadata = mode != 4 || board.data(forType: extra) == Data([3, 7])
                            let respected = userCount == nil || board.changeCount == userCount
                            let good = success == (mode == 0) && content && metadata && respected
                            if !good { bad += 1 }
                            if trial == 0 {
                                print(
                                    "LAB change.revision",
                                    [
                                        board === unique ? 1 : 0, privacy ? 1 : 0, restore ? 1 : 0,
                                        mode, written! - initial, post - written!,
                                        board.changeCount - post, success ? 1 : 0, content ? 1 : 0,
                                        metadata ? 1 : 0, respected ? 1 : 0,
                                    ])
                            }
                        }
                    }
                }
            }
        }
        var recovered = 0
        for board in [unique, .general] {
            recovered += try await checkRejected(board)
            for restore in [false, true] { try await checkRestart(board, restore: restore) }
        }
        print("LAB change.restarted", [128])
        print("LAB change.recovered", [recovered])
        precondition(recovered == 16)
        print("LAB change.summary", [cases, bad])
        fflush(stdout)
        if cases != 200 || bad > 0 { exit(7) }
    }
}
