import AppKit
import Combine

/// Exploratory vertical slice. Compare native AppKit controls, text, symbols
/// and accessibility with the existing SwiftUI sound page at the same size.
/// Not production code. Other tabs and custom knob/hover styling deliberately
/// excluded from the sound-only comparison.
@MainActor final class NativeSound: NSView {
    private let app: AppController
    private let effects = NSSegmentedControl(
        labels: ["Simple", "Classic", "Off"], trackingMode: .selectOne, target: nil, action: nil)
    private let volume = NSSlider(value: 0.8, minValue: 0, maxValue: 1, target: nil, action: nil)
    private let mode = NSPopUpButton()
    private let automatic = NSSwitch()
    private let microphone = NSPopUpButton()
    private let activity = NSTextField(labelWithString: "")
    private let message = NSTextField(wrappingLabelWithString: "")
    private var observation = Set<AnyCancellable>()
    private let defaults = SettingsDefaults.store
    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }
    private var dark: Bool { effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua }
    init(_ app: AppController) {
        self.app = app
        super.init(frame: NSRect(x: 0, y: 0, width: 750, height: 508))
        autoresizingMask = [.height, .width]
        let icons = ["house.fill", "gearshape", "speaker.wave.2.fill", "book.fill"]
        for (index, title) in ["Library", "Configuration", "Sound", "Models library"].enumerated() {
            let button = NSButton(
                title: title,
                image: NSImage(systemSymbolName: icons[index], accessibilityDescription: nil)!,
                target: self, action: #selector(navigate))
            button.tag = index
            button.isBordered = false
            button.alignment = .left
            button.font = .systemFont(ofSize: 13, weight: .medium)
            put(button, 21, CGFloat([58, 105, 140, 175][index]), 145, 35)
        }
        let brand = NSTextField(labelWithString: "LightTTS")
        brand.font = .systemFont(ofSize: 12, weight: .semibold)
        put(brand, 42, 466, 105, 18)
        brand.autoresizingMask = [.minYMargin]
        for (index, s) in [
            "Sound", "Sound effects", "Volume", "Recording", "Sound while recording",
            "Automatically increase microphone volume",
        ].enumerated() {
            let label = NSTextField(labelWithString: s)
            label.font = .systemFont(
                ofSize: 13, weight: index == 0 ? .bold : index == 3 ? .semibold : .regular)
            let x: CGFloat = index == 0 ? 201 : index == 3 ? 209 : 225
            put(label, x, CGFloat([16, 83, 132, 183, 228, 274][index]), index == 5 ? 298 : 183, 19)
        }
        put(activity, 366, 16, 310, 20, trailing: true)
        activity.font = .systemFont(ofSize: 11)
        activity.alignment = .right
        activity.setAccessibilityIdentifier("lighttts.inputStatus")
        microphone.setAccessibilityIdentifier("lighttts.microphone")
        microphone.setAccessibilityLabel("Select microphone")
        microphone.toolTip = "Select microphone"
        microphone.target = self
        microphone.action = #selector(input)
        put(microphone, 690, 8, 42, 30, trailing: true)
        effects.setAccessibilityLabel("Sound effects")
        effects.segmentStyle = .rounded
        effects.target = self
        effects.action = #selector(update)
        put(effects, 541, 75, 170, 32, trailing: true)
        volume.setAccessibilityLabel("Volume")
        volume.trackFillColor = .systemPink
        volume.target = self
        volume.action = #selector(update)
        put(volume, 470, 126, 211, 28, trailing: true)
        for (i, symbol) in ["speaker.fill", "speaker.wave.2.fill"].enumerated() {
            let button = NSButton(
                image: NSImage(
                    systemSymbolName: symbol,
                    accessibilityDescription: i == 0 ? "Start sound" : "Stop sound")!, target: self,
                action: #selector(preview))
            button.tag = i
            button.isBordered = false
            put(button, i == 0 ? 441 : 684, 126, 24, 28, trailing: true)
        }
        mode.addItems(withTitles: ["Keep Playing", "Pause", "Mute", "Lower"])
        mode.target = self
        mode.action = #selector(update)
        mode.setAccessibilityLabel("Sound while recording")
        mode.toolTip =
            "Pause controls Music and Spotify (macOS asks once per app). Mute and Lower reduce output volume while recording."
        put(mode, 564, 220, 148, 30, trailing: true)
        automatic.target = self
        automatic.action = #selector(update)
        automatic.setAccessibilityLabel("Automatically increase microphone volume")
        automatic.toolTip = "Increase input volume while recording"
        put(automatic, 668, 268, 44, 28, trailing: true)
        put(message, 225, 327, 480, 105)
        message.font = .systemFont(ofSize: 11)
        message.autoresizingMask = [.width]
        app.signalLabel.$value.sink { [weak self] value in self?.activity.stringValue = value ?? ""
        }.store(in: &observation)
        for changes in [app.objectWillChange, InputCatalogue.shared.objectWillChange] {
            changes.receive(on: RunLoop.main).sink { [weak self] _ in self?.read() }.store(
                in: &observation)
        }
        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.read() }.store(
                in: &observation)
        read()
    }
    required init?(coder: NSCoder) { fatalError() }
    private func put(
        _ v: NSView, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, trailing: Bool = false
    ) {
        v.frame = NSRect(x: x, y: y, width: w, height: h)
        v.autoresizingMask = trailing ? [.minXMargin] : []
        addSubview(v)
    }
    private func read() {
        let style = defaults.string(forKey: "soundEffects") ?? "Classic"
        effects.selectedSegment = ["Simple", "Classic", "Off"].firstIndex(of: style) ?? 1
        volume.doubleValue = defaults.object(forKey: "soundVolume") as? Double ?? 0.8
        mode.selectItem(withTitle: defaults.string(forKey: "recordingSound") ?? "Pause")
        automatic.state = defaults.bool(forKey: "increaseMicVolume") ? .on : .off
        message.stringValue = app.message
        let selection = InputSelection.current
        let choices = InputCatalogue.shared.choices(for: selection)
        microphone.removeAllItems()
        for device in choices {
            microphone.addItem(withTitle: device.name)
            microphone.lastItem?.representedObject = device.id
            if device.id == selection { microphone.select(microphone.lastItem) }
        }
    }
    @objc private func input() {
        guard let id = microphone.selectedItem?.representedObject as? String else { return }
        InputSelection.current = id
    }
    @objc private func navigate(_ button: NSButton) {
        app.selectSettings(["Library", "Configuration", "Sound", "Models"][button.tag])
    }
    @objc private func preview(_ button: NSButton) {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] != "github-hosted")
        AudioSettings.cue(start: button.tag == 0)
    }
    @objc private func update(_ sender: NSControl) {
        switch sender {
        case effects:
            defaults.set(effects.label(forSegment: effects.selectedSegment), forKey: "soundEffects")
        case volume: defaults.set(volume.doubleValue, forKey: "soundVolume")
        case mode:
            if let choice = mode.titleOfSelectedItem {
                defaults.set(choice, forKey: "recordingSound")
                if choice == "Pause" {
                    precondition(
                        ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] != "github-hosted"
                    )
                    AutomationPlayers.requestRunning()
                }
            }
        case automatic: defaults.set(automatic.state == .on, forKey: "increaseMicVolume")
        default: preconditionFailure()
        }
    }
    override func draw(_ dirty: NSRect) {
        let background =
            dark
            ? NSColor(srgbRed: 43 / 255, green: 48 / 255, blue: 53 / 255, alpha: 1)
            : NSColor(white: 0.95, alpha: 1)
        background.setFill()
        bounds.fill()
        (dark
            ? NSColor(srgbRed: 58 / 255, green: 62 / 255, blue: 69 / 255, alpha: 1)
            : NSColor(white: 0.91, alpha: 1)).setFill()
        NSRect(x: 0, y: 0, width: 184, height: bounds.height).fill()
        NSColor.labelColor.withAlphaComponent(0.09).setFill()
        NSBezierPath(
            roundedRect: NSRect(x: 12, y: 140, width: 160, height: 35), xRadius: 10, yRadius: 10
        ).fill()
        NSBezierPath(
            roundedRect: NSRect(x: 12, y: bounds.height - 47, width: 160, height: 35), xRadius: 9,
            yRadius: 9
        ).fill()
        for (origin, height, separator) in [(64, 101, 118), (207, 98, 259)] {
            let card = NSBezierPath(
                roundedRect: NSRect(
                    x: 209, y: CGFloat(origin), width: bounds.width - 233, height: CGFloat(height)),
                xRadius: 18, yRadius: 18)
            (dark
                ? NSColor(srgbRed: 58 / 255, green: 63 / 255, blue: 68 / 255, alpha: 1)
                : NSColor(white: 253 / 255, alpha: 1)).setFill()
            card.fill()
            NSColor.labelColor.withAlphaComponent(0.1).set()
            card.lineWidth = 0.5
            card.stroke()
            NSRect(x: 225, y: CGFloat(separator), width: bounds.width - 265, height: 0.5).fill()
        }
    }
}
