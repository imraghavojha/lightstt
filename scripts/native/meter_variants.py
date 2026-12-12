"""Same release binary, optional vector template, deferred construction, meter work."""
from pathlib import Path
import sys
root=Path(sys.argv[1])/'Sources/LightTTS'
def edit(rel, before, after):
    p=root/rel
    s=p.read_text()
    assert s.count(before)==1, before
    p.write_text(s.replace(before,after))

def extra(rel, code):
    p=root/rel
    p.write_text(p.read_text()+'\n'+code)

menu='Views/MenuBar/MenuBarController.swift'
view='Views/Popup/RecordingHUDView.swift'
edit('LightTTSApp.swift', 'delegate?.catalogDidLoad()', '''delegate?.catalogDidLoad()
            Task { @MainActor in await menu.sampleMeter() }''')
extra(menu, Path('scripts/native/Meter.swift').read_text())
edit(menu, '        let configuration = NSImage.SymbolConfiguration(pointSize: 15, weight: .semibold)', '''        if MeterVariant.mark { return MeterVariant.glyph("waveform", 15, .black, true) }
        let configuration = NSImage.SymbolConfiguration(pointSize: 15, weight: .semibold)''')
edit(view, '        let configuration = NSImage.SymbolConfiguration(pointSize: size, weight: weight)', '''        if MeterVariant.mark, ["waveform", "xmark", "checkmark"].contains(name) {
            let icon = MeterVariant.glyph(name, size, color.withAlphaComponent(alpha), false)
            symbols[key] = icon
            return icon
        }
        let configuration = NSImage.SymbolConfiguration(pointSize: size, weight: weight)''')
edit(view, '    private let label = NSTextField(wrappingLabelWithString: "")','    private var messageLabel: NSTextField?')
p=root/view
s=p.read_text()
a=s.index('        badge.contents = Self.symbol')
b=s.index('        badge.bounds = ',a)
badge=s[a:b]
s=s[:a]+'''        if !MeterVariant.lazyViews { prepareBadge() }
'''+s[b:]
a=s.index('        label.isEditable = false')
b=s.index('        closeButton.isBordered',a)
label=s[a:b]
s=s[:a]+'''        if !MeterVariant.lazyViews { _ = prepareLabel() }
'''+s[b:]
s=s.replace('        label.alphaValue = 0','        messageLabel?.alphaValue = 0')
s=s.replace('        label.stringValue = text','''        if text.isEmpty, messageLabel == nil { return }
        let label = prepareLabel()
        label.stringValue = text''')
s=s.replace('            self.badge.position = trailing', '''            if showBadge { self.prepareBadge() }
            self.badge.position = trailing''')
s=s.replace('    private func startSpinner() {','''    private func prepareBadge() {
        guard badge.contents == nil else { return }
''' + badge + '''    }
    private func prepareLabel() -> NSTextField {
        if let messageLabel { return messageLabel }
        let label = NSTextField(wrappingLabelWithString: "")
''' + label + '''        messageLabel = label
        return label
    }

    private func startSpinner() {''')
s=s.replace('        let target = CGFloat(min(1, max(0, value)))','''        MeterVariant.samples += 1
        let target = CGFloat(min(1, max(0, value)))''')
s=s.replace('        // Rise quickly, fall gently.', '''        if MeterVariant.lean && target == level { return }
        // Rise quickly, fall gently.''')
s=s.replace('        layoutBars()\n        if case .island', '''        if MeterVariant.lean {
            let heights = isIsland ? Self.islandBars : Self.miniBars
            let minimum: CGFloat = isIsland ? 3 : 2
            for (i, bar) in bars.enumerated() {
                bar.bounds.size.height = minimum + level * heights[i]
            }
        } else { layoutBars() }
        if case .island''')
p.write_text(s)
edit('AudioCapture.swift','                while let self {', '''                let began = ProcessInfo.processInfo.systemUptime
                while let self {''')
edit('AudioCapture.swift','                    Thread.sleep(forTimeInterval: Double(buffer.frameLength) / 16000)', '''                    let remaining = began + Double(file.framePosition) / 16000 - ProcessInfo.processInfo.systemUptime
                    if remaining > 0 { Thread.sleep(forTimeInterval: remaining) }''')
