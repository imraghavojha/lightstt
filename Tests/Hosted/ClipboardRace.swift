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
        guard mode != 0 else { return }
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
        print("LAB change.summary", [cases, bad])
        fflush(stdout)
        if cases != 200 || bad > 0 { exit(7) }
    }
}
