import AppKit

/// The three small shapes used on the menu and recording path. Render at
/// the current backing scale without loading the symbol catalogue on launch.
@MainActor enum RecordingGlyph: String {
    case waveform, checkmark, xmark

    func image(_ size: CGFloat, _ color: NSColor, template: Bool = false) -> NSImage {
        let width = floor(size * (self == .waveform ? 1.18 : 1))
        let image = NSImage(size: NSSize(width: width, height: width), flipped: false) { rect in
            color.setStroke()
            let unit = rect.width / 18
            let line = NSBezierPath()
            line.lineWidth = unit * 2.05
            line.lineCapStyle = .round
            line.lineJoinStyle = .round
            if self == .waveform {
                for (i, value) in [6.0, 11.0, 16.0, 9.0, 5.0].enumerated() {
                    let x = (1.8 + 3.6 * CGFloat(i)) * unit
                    line.move(to: .init(x: x, y: unit * (10 - value / 2)))
                    line.line(to: .init(x: x, y: unit * (8 + value / 2)))
                }
            } else if self == .xmark {
                line.move(to: .init(x: 2 * unit, y: 2 * unit))
                line.line(to: .init(x: 16 * unit, y: 16 * unit))
                line.move(to: .init(x: 16 * unit, y: 2 * unit))
                line.line(to: .init(x: 2 * unit, y: 16 * unit))
                line.lineWidth = unit * 2.8
            } else {
                line.move(to: .init(x: 2 * unit, y: 9 * unit))
                line.line(to: .init(x: 7 * unit, y: 4 * unit))
                line.line(to: .init(x: 16 * unit, y: 15 * unit))
            }
            line.stroke()
            return true
        }
        image.isTemplate = template
        if template { image.accessibilityDescription = "LightTTS" }
        return image
    }
}
