import AppKit
import LightTTSRuntime
import XCTest

@testable import LightTTS

@MainActor
final class ClipboardSessionTests: XCTestCase {
    func testWaitForQuitRestoresEveryItemAndRepresentation() async throws {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let kind = NSPasteboard.PasteboardType("com.lighttts.fixture")
        let item = NSPasteboardItem()
        let data = Data([0, 8, 0, 255])
        item.setString("original", forType: .string)
        item.setData(data, forType: kind)
        let other = NSPasteboardItem()
        other.setString("other", forType: .string)
        XCTAssertTrue(board.writeObjects([item, other]))
        let owner = ClipboardSession(board: board, delay: 30_000_000)
        let start = owner.receipt()
        let snapshot = try ClipboardSession.capture(board, restore: true)
        let transcript = String(repeating: "α 👩🏽‍💻 e\u{301}\n", count: 1_000)
        try owner.publish(
            transcript, allowClipboardHistory: false, capture: snapshot, receipt: start)
        XCTAssertEqual(board.string(forType: .string), transcript)
        let pending = owner.receipt()
        await owner.finish()
        let items = try XCTUnwrap(board.pasteboardItems)
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items.first?.string(forType: .string), "original")
        XCTAssertEqual(items.first?.data(forType: kind), data)
        XCTAssertEqual(items.last?.string(forType: .string), "other")
        XCTAssertTrue(pending.mayPublish())
        XCTAssertFalse(start.mayPublish())
    }

    func testSecondTakeInheritsOriginalAndCopyOnlySupersedesRestoration() async throws {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let owner = ClipboardSession(board: board, delay: 20_000_000)
        try owner.write("original", allowClipboardHistory: true)
        func paste(_ text: String) throws {
            let snapshot = try ClipboardSession.capture(board, restore: true)
            try owner.publish(text, allowClipboardHistory: false, capture: snapshot)
        }
        try paste("a")
        try paste("b")
        XCTAssertEqual(board.string(forType: .string), "b")
        await owner.finish()
        XCTAssertEqual(board.string(forType: .string), "original")
        try paste("c")
        try owner.write("explicit copy", allowClipboardHistory: true)
        try await Task.sleep(nanoseconds: 40_000_000)
        XCTAssertEqual(board.string(forType: .string), "explicit copy")
    }

    func testUserChangeWinsBeforePublicationAndRestoreIncludingSameContents() async throws {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let owner = ClipboardSession(board: board, delay: 20_000_000)
        try owner.write("original", allowClipboardHistory: true)
        let before = owner.receipt()
        let snapshot = try ClipboardSession.capture(board, restore: true)
        try owner.publish("abc", allowClipboardHistory: true, capture: snapshot, receipt: before)
        let next = owner.receipt()
        board.clearContents()
        XCTAssertTrue(board.setString("abc", forType: .string))
        let userVersion = board.changeCount
        await owner.finish()
        XCTAssertEqual(board.changeCount, userVersion)
        XCTAssertFalse(next.mayPublish())
        let now = try ClipboardSession.capture(board, restore: true)
        XCTAssertThrowsError(
            try owner.publish("xyz", allowClipboardHistory: true, capture: now, receipt: next))
        XCTAssertThrowsError(
            try owner.publish("xyz", allowClipboardHistory: true, capture: snapshot))
        XCTAssertEqual(board.changeCount, userVersion)
        XCTAssertEqual(board.string(forType: .string), "abc")
    }

    func testEmptyBoardRemainsEmptyAfterRestore() async throws {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        board.clearContents()
        let owner = ClipboardSession(board: board, delay: 1)
        let snapshot = try ClipboardSession.capture(board, restore: true)
        try owner.publish("fixture", allowClipboardHistory: false, capture: snapshot)
        await owner.finish()
        XCTAssertTrue(board.pasteboardItems?.isEmpty ?? true)
    }
    func testCopyOnlyUsesTheStopTicketAtTheLastWrite() throws {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let owner = ClipboardSession(board: board)
        let sink: any TranscriptClipboard = owner
        let stop = owner.receipt()
        XCTAssertTrue(stop.mayPublish())
        board.clearContents()
        XCTAssertTrue(board.setString("manual", forType: .string))
        let revision = board.changeCount
        XCTAssertThrowsError(try sink.write("racing", allowClipboardHistory: true, for: stop))
        XCTAssertEqual(board.changeCount, revision)
        XCTAssertEqual(board.string(forType: .string), "manual")
        XCTAssertFalse(stop.submitted)
    }

    func testExplicitLibraryCopySupersedesPendingRestoreAndHasIdenticalPrivacyTypes() async throws {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let owner = ClipboardSession(board: board, delay: 25_000_000)
        let text = String(repeating: "e\u{301} 🎙️", count: 4000)
        for allowed in [false, true] {
            defaults.set(allowed, forKey: "clipboardHistory")
            let snapshot = try ClipboardSession.capture(board, restore: true)
            try owner.publish("pending", allowClipboardHistory: true, capture: snapshot)
            let before = board.changeCount
            try writeTranscriptToClipboard("", using: owner, defaults: defaults)
            XCTAssertEqual(before, board.changeCount)
            try writeTranscriptToClipboard(text, using: owner, defaults: defaults)
            let after = board.changeCount
            await owner.finish()
            try await Task.sleep(nanoseconds: 50_000_000)
            XCTAssertEqual(after, board.changeCount)
            let actual = try XCTUnwrap(board.pasteboardItems?.first)
            XCTAssertTrue(actual.string(forType: .string)?.utf8.elementsEqual(text.utf8) == true)
            for name in ["org.nspasteboard.TransientType", "org.nspasteboard.ConcealedType"] {
                XCTAssertEqual(actual.types.contains(NSPasteboard.PasteboardType(name)), !allowed)
            }
        }
    }
}

extension ClipboardSessionTests {
    func testPendingPasteProtectsPublishedValueUntilReadAndRespectsTakeover() async throws {
        for mode in ["read", "copy", "supersede", "timeout"] {
            let board = NSPasteboard.withUniqueName()
            defer { board.releaseGlobally() }
            let owner = ClipboardSession(board: board, delay: 20_000_000)
            try owner.write("original", allowClipboardHistory: true)
            let receipt = owner.receipt()
            let snapshot = try ClipboardSession.capture(board, restore: true)
            try owner.publish(
                "pending", allowClipboardHistory: false, capture: snapshot, receipt: receipt)
            let check = PasteObservation(duration: .milliseconds(mode == "timeout" ? 450 : 2500)) {
                _ in
            }
            receipt.submit(observing: check)
            try await Task.sleep(nanoseconds: 80_000_000)
            XCTAssertEqual(board.string(forType: .string), "pending")
            if mode == "copy" {
                board.clearContents()
                XCTAssertTrue(board.setString("manual", forType: .string))
            }
            if mode == "supersede" {
                try owner.write("manual", allowClipboardHistory: true)
            }
            if mode != "timeout" { check.observe { _ in .observed } }
            let evidence = await receipt.observedPaste()
            XCTAssertEqual(evidence, mode != "timeout")
            await owner.finish()
            XCTAssertEqual(
                board.string(forType: .string),
                mode == "read" || mode == "timeout" ? "original" : "manual")
        }
    }
}
