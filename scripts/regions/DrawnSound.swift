import AppKit
import Combine

/// Cost study for custom AppKit styling with actual, distinct controls.
/// Icons and labels draw into one background. Interactive regions have their
/// own focus, identifier, label and AXPress through native button behavior.
@MainActor final class DrawnSound: NSView {
    private let app: AppController
    private let prefs = SettingsDefaults.store
    private var subscriptions = Set<AnyCancellable>()
    private var widgets: [NSButton] = []
    private var name: String {
        InputCatalogue.shared.choices(for: InputSelection.current).first(where: {
            $0.id == InputSelection.current
        })?.name ?? ""
    }
    private var dark: Bool { effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }
    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }
    private let tabs = ["Library", "Configuration", "Sound", "Models library"]
    private let sounds = ["Simple", "Classic", "Off"]
    private let icons = ["house.fill", "gearshape", "speaker.wave.2.fill", "book.fill"]
    private let modes = ["Keep Playing", "Pause", "Mute", "Lower"]
    private let toggleLabel = "Automatically increase microphone volume"
    private let slider = Volume()
    private let activity = NSTextField(labelWithString: "")
    init(_ app: AppController) {
        self.app = app
        super.init(frame: NSRect(x: 0, y: 0, width: 750, height: 508))
        autoresizingMask = [.width, .height]
        for i in tabs.indices {
            button(tabs[i], 12, CGFloat([58, 105, 140, 175][i]), 160, 35, fixed: true)
        }
        button("Select microphone", 700, 10, 28, 28)
        widgets.last?.setAccessibilityIdentifier("lighttts.microphone")
        for i in sounds.indices {
            button(sounds[i], 545 + CGFloat(62 * i), 79, i == 2 ? 40 : 62, 24)
        }
        button("Start sound", 442, 124, 24, 28)
        button("Stop sound", 687, 124, 24, 28)
        button("Sound while recording", 565, 217, 145, 30)
        button(toggleLabel, 665, 267, 43, 24)
        slider.frame = NSRect(x: 469, y: 124, width: 211, height: 28)
        slider.autoresizingMask = [.minXMargin]
        addSubview(slider)
        activity.frame = NSRect(x: 340, y: 14, width: 352, height: 20)
        activity.autoresizingMask = [.minXMargin]
        activity.font = .systemFont(ofSize: 11)
        activity.setAccessibilityIdentifier("lighttts.inputStatus")
        activity.alignment = .right
        activity.lineBreakMode = .byTruncatingTail
        addSubview(activity)
        app.signalLabel.$value.sink { [weak self] value in self?.activity.stringValue = value ?? ""
        }.store(in: &subscriptions)
        for changes in [app.objectWillChange, InputCatalogue.shared.objectWillChange] {
            changes.receive(on: RunLoop.main).sink { [weak self] _ in self?.refresh() }.store(
                in: &subscriptions)
        }
        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.refresh() }.store(
                in: &subscriptions)
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }
    private func button(
        _ label: String, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat,
        fixed: Bool = false
    ) {
        let b = NSButton(frame: NSRect(x: x, y: y, width: width, height: height))
        b.isBordered = false
        b.title = ""
        b.tag = widgets.count
        b.toolTip = label
        b.autoresizingMask = fixed ? [] : [.minXMargin]
        b.target = self
        b.action = #selector(action)
        b.setAccessibilityLabel(label)
        widgets.append(b)
        addSubview(b)
    }
    private var mode: String { prefs.string(forKey: "recordingSound") ?? "Pause" }
    private var effect: String { prefs.string(forKey: "soundEffects") ?? "Classic" }
    private var raised: Bool { prefs.bool(forKey: "increaseMicVolume") }
    private func refresh() {
        widgets[4].setAccessibilityValue(name)
        for (i, s) in sounds.enumerated() { widgets[5 + i].setAccessibilityValue(s == effect) }
        widgets[10].setAccessibilityValue(mode)
        widgets[11].setAccessibilityValue(raised)
        slider.needsDisplay = true
        needsDisplay = true
    }
    @objc private func action(_ item: NSButton) {
        switch item.tag {
        case 0...3: app.selectSettings(item.tag == 3 ? "Models" : tabs[item.tag])
        case 5...7: prefs.set(sounds[item.tag - 5], forKey: "soundEffects")
        case 4, 10:
            let m = NSMenu()
            let device = item.tag == 4
            let choices =
                device
                ? InputCatalogue.shared.choices(for: InputSelection.current)
                    .map { ($0.name, $0.id, $0.id == InputSelection.current) }
                : modes.map { ($0, $0, $0 == mode) }
            for (label, key, selected) in choices {
                let entry = m.addItem(
                    withTitle: label, action: #selector(choose), keyEquivalent: "")
                entry.target = self
                entry.state = selected ? .on : .off
                entry.representedObject = key
                entry.tag = item.tag
            }
            m.popUp(positioning: nil, at: .zero, in: item)
        case 11: prefs.set(!raised, forKey: "increaseMicVolume")
        case 8, 9:
            precondition(
                ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] != "github-hosted")
            AudioSettings.cue(start: item.tag == 8)
        default: preconditionFailure()
        }
    }
    @objc private func choose(_ item: NSMenuItem) {
        guard let key = item.representedObject as? String else { return }
        if item.tag == 4 {
            InputSelection.current = key
        } else {
            prefs.set(key, forKey: "recordingSound")
            if key == "Pause" {
                precondition(
                    ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] != "github-hosted")
                AutomationPlayers.requestRunning()
            }
        }
    }
    override func draw(_ dirty: NSRect) {
        let fg = NSColor.labelColor.withAlphaComponent(0.8)
        let subtle = NSColor.labelColor.withAlphaComponent(0.08)
        func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor {
            NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: 1)
        }
        func round(_ rect: NSRect, _ radius: CGFloat, _ fill: NSColor) {
            let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
            fill.setFill()
            path.fill()
            subtle.setStroke()
            path.lineWidth = 0.5
            path.stroke()
        }
        func title(
            _ s: String, _ x: CGFloat, _ y: CGFloat, _ w: NSFont.Weight = .regular,
            _ size: CGFloat = 13, _ tint: NSColor? = nil
        ) {
            (s as NSString).draw(
                at: NSPoint(x: x, y: y),
                withAttributes: [
                    .font: NSFont.systemFont(ofSize: size, weight: w), .foregroundColor: tint ?? fg,
                ])
        }
        func glyph(_ name: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ tint: NSColor) {
            let cfg = NSImage.SymbolConfiguration(pointSize: size, weight: .semibold).applying(
                .init(paletteColors: [tint]))
            NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(
                cfg)?
                .draw(
                    in: NSRect(x: x, y: y, width: size, height: size), from: .zero,
                    operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        }
        (dark ? color(43, 48, 53) : color(242, 242, 242)).setFill()
        bounds.fill()
        (dark ? color(58, 62, 69) : color(232, 232, 232)).setFill()
        NSRect(x: 0, y: 0, width: 184, height: bounds.height).fill()
        round(widgets[2].frame, 10, subtle)
        for i in tabs.indices {
            let y = widgets[i].frame.minY
            round(
                NSRect(x: 20, y: y + 7.5, width: 20, height: 20), 5,
                i == 0 ? color(255, 107, 48) : color(80, 80, 80))
            glyph(icons[i], 24, y + 11.5, 12, .white)
            title(tabs[i], 45, y + 9, .medium)
        }
        round(
            NSRect(x: 12, y: bounds.height - 47, width: 160, height: 35), 9,
            NSColor.white.withAlphaComponent(dark ? 0.07 : 0.55))
        glyph("waveform", 22, bounds.height - 36, 13, fg)
        title("LightTTS", 42, bounds.height - 37, .semibold, 12)
        title("Sound", 201, 16, .bold)
        round(widgets[4].frame, 14, subtle)
        glyph("laptopcomputer", widgets[4].frame.midX - 7, 17, 14, fg)
        for (origin, height, separator) in [(64, 101, 118), (207, 98, 259)] {
            round(
                NSRect(
                    x: 209, y: CGFloat(origin), width: bounds.width - 233, height: CGFloat(height)),
                18, dark ? color(58, 63, 68) : color(253, 253, 253))
            subtle.setFill()
            NSRect(x: 225, y: CGFloat(separator), width: bounds.width - 265, height: 0.5).fill()
        }
        title("Sound effects", 225, 83)
        title("Volume", 225, 132)
        title("Recording", 209, 183, .semibold)
        title("Sound while recording", 225, 226)
        title(toggleLabel, 225, 272)
        glyph("questionmark.circle", 497, 274, 12, fg)
        let start = widgets[5].frame
        round(NSRect(x: start.minX - 2, y: 77, width: 168, height: 28), 9, subtle)
        for i in 0..<3 {
            let frame = widgets[5 + i].frame
            let selected = effect == sounds[i]
            if selected { round(frame, 7, dark ? color(91, 93, 99) : .white) }
            title(
                sounds[i], frame.minX + (i == 2 ? 10 : 12), 83, selected ? .semibold : .regular, 12)
        }
        glyph("speaker.fill", widgets[8].frame.minX + 6, 132, 12, fg)
        glyph("speaker.wave.2.fill", widgets[9].frame.minX + 4, 130, 16, fg)
        let f = widgets[10].frame
        round(f, 9, subtle)
        glyph(
            mode == "Pause"
                ? "pause.circle" : (mode == "Mute" ? "speaker.slash" : "speaker.wave.2"),
            f.minX + 9, 225, 14, fg)
        title(mode, f.minX + 31, 224)
        glyph("chevron.up.chevron.down", f.maxX - 20, 227, 10, fg)
        let sw = widgets[11].frame
        round(sw, 12, raised ? .systemPink : subtle)
        round(
            NSRect(x: raised ? sw.maxX - 22 : sw.minX + 2, y: sw.minY + 2, width: 20, height: 20),
            10, .white)
        if !app.message.isEmpty {
            (app.message as NSString).draw(
                in: NSRect(x: 224, y: 316, width: bounds.width - 268, height: 130),
                withAttributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: fg])
        }
    }
}
@MainActor private final class Volume: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        setAccessibilityElement(true)
        setAccessibilityLabel("Volume")
        setAccessibilityRole(.slider)
    }
    required init?(coder: NSCoder) { fatalError() }
    private var value: Double {
        get { SettingsDefaults.store.object(forKey: "soundVolume") as? Double ?? 0.8 }
        set {
            let number = min(1, max(0, newValue))
            SettingsDefaults.store.set(number, forKey: "soundVolume")
            setAccessibilityValue(number)
            needsDisplay = true
        }
    }
    override func accessibilityPerformIncrement() -> Bool {
        value += 0.05
        return true
    }
    override func accessibilityPerformDecrement() -> Bool {
        value -= 0.05
        return true
    }
    override func mouseDown(with event: NSEvent) { mouseDragged(with: event) }
    override func mouseDragged(with event: NSEvent) {
        value = (convert(event.locationInWindow, from: nil).x - 10) / (bounds.width - 20)
    }
    override func draw(_ rect: NSRect) {
        let track = bounds.width - 20
        func fill(_ rect: NSRect, _ color: NSColor) {
            color.setFill()
            NSBezierPath(roundedRect: rect, xRadius: rect.height / 2, yRadius: rect.height / 2)
                .fill()
        }
        fill(
            NSRect(x: 10, y: 11, width: track, height: 6),
            NSColor.labelColor.withAlphaComponent(0.15))
        fill(NSRect(x: 10, y: 11, width: track * value, height: 6), .systemPink)
        for index in 0...8 {
            fill(
                NSRect(x: 9 + CGFloat(index) * track / 8, y: 5, width: 2, height: 2),
                .tertiaryLabelColor)
        }
        fill(NSRect(x: track * value, y: 6, width: 20, height: 16), .white)
    }
}
