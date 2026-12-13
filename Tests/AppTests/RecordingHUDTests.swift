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
}
