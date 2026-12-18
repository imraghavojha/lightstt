import AppKit
import QuartzCore
import XCTest

@testable import LightTTS

@MainActor
final class RecordingHUDTests: XCTestCase {
    func testGlyphRenderingAndScale() throws {
        _ = NSApplication.shared
        for glyph in [RecordingGlyph.waveform, .checkmark, .xmark] {
            let template = glyph == .waveform
            let image = glyph.image(15, .black, template: template)
            XCTAssertEqual(image.isTemplate, template)
            let data = try XCTUnwrap(image.tiffRepresentation)
            let raster = try XCTUnwrap(NSBitmapImageRep(data: data))
            var visible = 0
            for x in 0..<raster.pixelsWide {
                for y in 0..<raster.pixelsHigh {
                    if (raster.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.2 { visible += 1 }
                }
            }
            XCTAssertGreaterThan(visible, 15)
            XCTAssertLessThan(visible, raster.pixelsWide * raster.pixelsHigh * 3 / 4)
        }
    }

    func testBothStylesRetainHeightAndClearStaleState() throws {
        _ = NSApplication.shared
        let hud = RecordingHUDView(frame: NSRect(x: 0, y: 0, width: 400, height: 160))
        let island = IslandMetrics(notchWidth: 140, notchHeight: 32, screenFrame: hud.bounds)
        let layers = try XCTUnwrap(hud.subviews.first?.layer?.sublayers)
        let spinner = try XCTUnwrap(layers.compactMap { $0 as? CAShapeLayer }.first)
        let meter = try XCTUnwrap(
            layers.flatMap { $0.sublayers ?? [] }.compactMap { $0 as? CAShapeLayer }.first)
        var cancels = 0
        hud.onCancel = { cancels += 1 }
        XCTAssertTrue(hud.subviews.compactMap { $0 as? NSTextField }.isEmpty)
        for style in [RecordingHUDStyle.mini, .island(island), .mini] {
            hud.setStyle(style)
            hud.apply(state: "starting", message: "", copied: false, appearing: true)
            hud.apply(state: "recording", message: "", copied: false, appearing: false)
            hud.setSignal(.silent)
            XCTAssertEqual(meter.strokeColor, NSColor.systemOrange.cgColor)
            hud.setLevel(0)
            var size = try XCTUnwrap(meter.path?.boundingBoxOfPath.size)
            XCTAssertEqual(size.height + meter.lineWidth, style == .mini ? 2 : 3, accuracy: 0.001)
            hud.setSignal(.receiving)
            XCTAssertEqual(meter.strokeColor, NSColor.white.cgColor)
            hud.setLevel(1)
            size = try XCTUnwrap(meter.path?.boundingBoxOfPath.size)
            XCTAssertEqual(size.height + meter.lineWidth, 16, accuracy: 0.001)
            XCTAssertEqual(size.width + meter.lineWidth, style == .mini ? 22 : 25, accuracy: 0.001)
            XCTAssertEqual(meter.lineCap, .round)
            var segments = 0
            meter.path?.applyWithBlock { if $0.pointee.type == .addLineToPoint { segments += 1 } }
            XCTAssertEqual(segments, 6)
            XCTAssertNotNil(meter.animation(forKey: "path"))
            hud.apply(state: "error", message: "Input stopped", copied: false, appearing: false)
            let label = try XCTUnwrap(hud.subviews.compactMap { $0 as? NSTextField }.first)
            XCTAssertEqual(label.stringValue, "Input stopped")
            XCTAssertEqual(label.alphaValue, 1)
            let close = try XCTUnwrap(hud.subviews.compactMap { $0 as? NSButton }.first)
            XCTAssertFalse(close.isHidden)
            close.performClick(nil)
            hud.apply(state: "done", message: "", copied: true, appearing: false)
            XCTAssertEqual(label.stringValue, style == .mini ? "Copied to clipboard" : "")
            hud.apply(state: "processing", message: "", copied: false, appearing: false)
            XCTAssertEqual(label.stringValue, "")
            XCTAssertEqual(label.alphaValue, 0)
            XCTAssertEqual(spinner.animation(forKey: "spin") != nil, style != .mini)
            hud.didHide()
            for layer in layers + [meter] {
                XCTAssertTrue(layer.animationKeys()?.isEmpty ?? true)
            }
            XCTAssertNil(spinner.animation(forKey: "spin"))
            XCTAssertNil(meter.animation(forKey: "path"))
            XCTAssertEqual(hud.accessibilityLabel(), "Idle")
            hud.apply(state: "error", message: "Error details", copied: false, appearing: true)
            hud.didHide()
            XCTAssertEqual(hud.accessibilityLabel(), "Idle")
            XCTAssertEqual(label.stringValue, "")
            XCTAssertNil(label.toolTip)
            hud.apply(state: "recording", message: "", copied: false, appearing: true)
            hud.setSignal(.silent)
            hud.didHide()
            XCTAssertEqual(meter.strokeColor, NSColor.white.cgColor)
        }
        XCTAssertEqual(cancels, 3)
    }

    func testPreviousClipboardOrErrorLabelCannotInterceptNextCancel() throws {
        _ = NSApplication.shared
        let frame = NSRect(x: 0, y: 0, width: 400, height: 160)
        let hud = RecordingHUDView(frame: frame)
        let parent = NSView(frame: frame)
        parent.addSubview(hud)
        let close = try XCTUnwrap(hud.subviews.compactMap { $0 as? NSButton }.first)
        var cancelled = 0
        hud.onCancel = { cancelled += 1 }
        for prior in ["done", "error", "loading"] {
            hud.apply(
                state: prior, message: "A long message about an unavailable input",
                copied: prior == "done", appearing: true)
            let label = try XCTUnwrap(hud.subviews.compactMap { $0 as? NSTextField }.first)
            XCTAssertFalse(label.isHidden)
            hud.didHide()
            hud.apply(state: "starting", message: "", copied: false, appearing: true)
            hud.apply(state: "recording", message: "", copied: false, appearing: false)
            hud.apply(state: "processing", message: "", copied: false, appearing: false)
            XCTAssertTrue(label.isHidden)
            let point = NSPoint(x: close.frame.midX, y: close.frame.midY)
            let target = try XCTUnwrap(hud.hitTest(point) as? NSButton)
            XCTAssertTrue(target === close)
            target.performClick(nil)
            hud.didHide()
        }
        XCTAssertEqual(cancelled, 3)
    }

    func testIslandDismissalCannotHideNextPresentation() async throws {
        _ = NSApplication.shared
        let defaults = UserDefaults.standard
        let previous = defaults.object(forKey: "recordingWindow")
        let popup = PopupPresenter()
        defer {
            popup.hide()
            defaults.set(previous, forKey: "recordingWindow")
        }
        defaults.set("Island", forKey: "recordingWindow")
        popup.show(state: "processing", message: "", copiedToClipboard: false)
        XCTAssertTrue(popup.visible)
        popup.hide(animated: true)
        XCTAssertFalse(popup.visible)
        popup.show(state: "recording", message: "", copiedToClipboard: false)
        try await Task.sleep(nanoseconds: 430_000_000)
        XCTAssertTrue(popup.visible)
        popup.hide()
        XCTAssertFalse(popup.visible)
    }

    /// A trace from an installed build showed the panel ordered front but absent from the
    /// active Space for days. The window still carried its all-Spaces tag and belonged to one
    /// Space. Recreate that membership and require the next popup on the active Space.
    func testStrandedPanelReturnsToActiveSpace() async throws {
        _ = NSApplication.shared
        let spaces = try XCTUnwrap(WindowSpaces(), "window server Space calls are unavailable")
        let defaults = UserDefaults.standard
        let previous = defaults.object(forKey: "recordingWindow")
        defer { defaults.set(previous, forKey: "recordingWindow") }
        var reproduced = false
        for style in ["Island", "Mini"] {
            defaults.set(style, forKey: "recordingWindow")
            let popup = PopupPresenter()
            defer { popup.hide() }
            func strand() async throws {
                spaces.strand(try XCTUnwrap(popup.windowNumber))
                try await Task.sleep(nanoseconds: 150_000_000)
            }
            popup.show(state: "recording", message: "", copiedToClipboard: false)
            try XCTSkipUnless(popup.onActiveSpace, "needs a window server session")
            XCTAssertTrue(popup.joinsSpaces)

            // Stranded while hidden, as between two recordings.
            popup.hide()
            try await strand()
            popup.show(state: "recording", message: "", copiedToClipboard: false)
            XCTAssertTrue(popup.visible, style)
            XCTAssertTrue(popup.onActiveSpace, style)

            // Stranded while the previous take's dismissal is still collapsing.
            popup.hide(animated: true)
            try await strand()
            popup.show(state: "recording", message: "", copiedToClipboard: false)
            XCTAssertTrue(popup.onActiveSpace, style)
            try await Task.sleep(nanoseconds: 430_000_000)
            XCTAssertTrue(popup.visible, style)
            XCTAssertTrue(popup.onActiveSpace, style)

            // Stranded while visible, then the state changes.
            try await strand()
            reproduced = reproduced || !popup.onActiveSpace
            popup.show(state: "error", message: "Input stopped", copiedToClipboard: false)
            XCTAssertTrue(popup.onActiveSpace, style)

            // Stranded while visible, then the user changes Space, with and without an owner.
            try await strand()
            NSWorkspace.shared.notificationCenter.post(
                name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
            XCTAssertTrue(popup.visible, style)
            XCTAssertTrue(popup.onActiveSpace, style)
            var redisplays = 0
            popup.redisplay = { [unowned popup] in
                redisplays += 1
                popup.show(state: "recording", message: "", copiedToClipboard: false)
            }
            try await strand()
            NSWorkspace.shared.notificationCenter.post(
                name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
            XCTAssertTrue(popup.onActiveSpace, style)
            XCTAssertEqual(redisplays, 1, style)

            // The replacement listens for the next change exactly once.
            NSWorkspace.shared.notificationCenter.post(
                name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
            XCTAssertEqual(redisplays, 2, style)
            XCTAssertTrue(popup.onActiveSpace, style)
            popup.hide()
            XCTAssertFalse(popup.visible, style)
        }
        // A session that keeps the panel in place cannot show the failure this guards.
        try XCTSkipUnless(reproduced, "the window server did not strand the panel")
    }
}

/// Private window server calls, resolved at run time, that reproduce a Space membership
/// AppKit has no public way to create.
private struct WindowSpaces {
    private typealias Connection = @convention(c) () -> UInt32
    private typealias Active = @convention(c) (UInt32) -> UInt64
    private typealias Managed = @convention(c) (UInt32) -> Unmanaged<CFArray>?
    private typealias Remove = @convention(c) (UInt32, CFArray, CFArray) -> Void
    private let connection: UInt32
    private let active: Active
    private let managed: Managed
    private let remove: Remove

    init?() {
        func symbol<T>(_ name: String, _ type: T.Type) -> T? {
            dlsym(UnsafeMutableRawPointer(bitPattern: -2), name).map {
                unsafeBitCast($0, to: type)
            }
        }
        guard let connection = symbol("CGSMainConnectionID", Connection.self),
            let active = symbol("CGSGetActiveSpace", Active.self),
            let managed = symbol("CGSCopyManagedDisplaySpaces", Managed.self),
            let remove = symbol("CGSRemoveWindowsFromSpaces", Remove.self)
        else { return nil }
        self.connection = connection()
        self.active = active
        self.managed = managed
        self.remove = remove
    }

    /// Leaves the window on one inactive Space, or on none when there is only one Space.
    func strand(_ window: Int) {
        var all: [UInt64] = []
        let displays = managed(connection)?.takeRetainedValue() as? [[String: Any]] ?? []
        for display in displays {
            for space in display["Spaces"] as? [[String: Any]] ?? [] {
                if let id = space["ManagedSpaceID"] as? Int { all.append(UInt64(id)) }
            }
        }
        let current = active(connection)
        let kept = all.first { $0 != current }
        remove(connection, [window] as CFArray, all.filter { $0 != kept } as CFArray)
    }
}
