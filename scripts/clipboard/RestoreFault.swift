import AppKit
import LightTTSRuntime

// No general pasteboard. Faults apply only to the original's restoration,
// independently of publication and any attempt to insert into an editor.
@main enum RestoreFault {
    enum Test: Int, CaseIterable {
        case control, type, denied, write, incomplete, returned, userBefore, userAfter
    }
    static var mode = Test.control
    static var target = kind
    static var fired = false
    static var writes = 0
    static var rejected = false
    static let kind = NSPasteboard.PasteboardType("test.lighttts.private.data")
    static let later = "manual change"
    static func stage(
        _ data: Data, on item: NSPasteboardItem, for type: NSPasteboard.PasteboardType
    ) -> Bool {
        if type == target && (mode == .denied || (mode == .type && !fired)) {
            fired = true
            return false
        }
        return item.setData(data, forType: type)
    }
    static func published(_ board: NSPasteboard) -> String? {
        rejected ? nil : board.string(forType: .string)
    }
    static func write(_ items: [NSPasteboardItem], _ board: NSPasteboard) -> Bool {
        writes += 1
        if !fired {
            switch mode {
            case .incomplete:
                fired = true
                return board.writeObjects([items[0]])
            case .write:
                fired = true
                return false
            case .userBefore:
                fired = true
                board.clearContents()
                precondition(board.setString(later, forType: .string))
                return false
            default: break
            }
        }
        return board.writeObjects(items)
    }
    static func read(_ board: NSPasteboard) -> [NSPasteboardItem]? {
        if !fired && (mode == .returned || mode == .userAfter) {
            fired = true
            if mode == .userAfter {
                board.clearContents()
                precondition(board.setString(later, forType: .string))
            }
            return nil
        }
        return board.pasteboardItems
    }
    static func original(_ i: Int) -> String { "User original \(i)" }
    static func blob(_ i: Int) -> Data { Data(repeating: UInt8(i + 3), count: 8193 + i) }
    static func seed(_ board: NSPasteboard) {
        let items = (0..<3).map { i -> NSPasteboardItem in
            let item = NSPasteboardItem()
            precondition(item.setString(original(i), forType: .string))
            precondition(item.setData(blob(i), forType: kind))
            return item
        }
        board.clearContents()
        precondition(board.writeObjects(items))
    }
    static func matches(_ board: NSPasteboard) -> Bool {
        guard let items = board.pasteboardItems, items.count == 3 else { return false }
        return items.enumerated().allSatisfy { i, item in
            item.string(forType: .string) == original(i) && item.data(forType: kind) == blob(i)
        }
    }

    @MainActor static func main() async throws {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        var failures = 0
        for inherited in [false, true] {
            for denyPost in [false, true] {
                for fault in Test.allCases {
                    seed(board)
                    let count = board.changeCount
                    let owner = ClipboardSession(board: board, delay: 30_000_000)
                    mode = .control
                    rejected = false
                    func attempt() throws {
                        let snap = try ClipboardSession.capture(board, restore: true)
                        try owner.publish("fixture", allowClipboardHistory: false, capture: snap)
                    }
                    if inherited { try attempt() }
                    // The second capture now contains our own private text.
                    // Its pending original must survive a failure to stage that capture.
                    target = inherited ? .string : kind
                    fired = false
                    mode = fault
                    writes = 0
                    rejected = denyPost
                    var success = false
                    do {
                        try attempt()
                        success = true
                    } catch {}
                    await owner.finish()
                    let user = [.userBefore, .userAfter].contains(mode)
                    let intact = user ? board.string(forType: .string) == later : matches(board)
                    let expected = !denyPost && fault != .denied
                    let untouched = fault != .denied || inherited || count == board.changeCount
                    let ok =
                        success == expected && intact && (fired || mode == .control) && untouched
                        && writes <= 2
                    if !ok { failures += 1 }
                    print(
                        "LAB rollback.case",
                        [
                            inherited ? 1 : 0, denyPost ? 1 : 0, mode.rawValue, fired ? 1 : 0,
                            writes, success ? 1 : 0, intact ? 1 : 0, untouched ? 1 : 0, ok ? 1 : 0,
                        ])
                    fflush(stdout)
                }
            }
        }
        print("LAB rollback.failures", failures)
        exit(failures == 0 ? 0 : 71)
    }
}
