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

# Keep capture, processing, interpolation, color and sample rate identical except
# for the no-motion and no-animation controls. Test one geometry update vs six.
edit(view, '        canvas.wantsLayer = true', '''        if MeterVariant.host { canvas.layer = CALayer() }
        canvas.wantsLayer = true''')
edit(view, '    private let barGroup = CALayer()', '''    private let barGroup: CALayer = MeterVariant.mirror ? CAReplicatorLayer() : CALayer()
    private let stroke = CAShapeLayer()''')
edit(view, '        for _ in 0..<6 {', '''        if MeterVariant.path {
            stroke.fillColor = nil
            stroke.strokeColor = NSColor.white.cgColor
            stroke.lineCap = .round
            barGroup.addSublayer(stroke)
        }
        for _ in 0..<(MeterVariant.path ? 0 : (MeterVariant.mirror ? 3 : 6)) {''')
edit(view,'        for bar in bars { bar.backgroundColor = color.cgColor }','''        if MeterVariant.path { stroke.strokeColor = color.cgColor }
        for bar in bars { bar.backgroundColor = color.cgColor }''')
edit(view,'            for bar in bars { bar.backgroundColor = .white }','''            if MeterVariant.path { stroke.strokeColor = NSColor.white.cgColor }
            for bar in bars { bar.backgroundColor = .white }''')
edit(view, '        MeterVariant.samples += 1','''        MeterVariant.samples += 1
        if MeterVariant.name == "still" { return }''')
edit(view,'        CATransaction.setAnimationDuration(interval)', '''        if MeterVariant.name == "direct" { CATransaction.setDisableActions(true) }
        CATransaction.setAnimationDuration(interval)''')
edit(view,'        if MeterVariant.lean {', '''        if MeterVariant.path {
            drawMeter(duration: interval)
        } else if MeterVariant.lean {''')
edit(view,'        let total = CGFloat(bars.count) * width + CGFloat(bars.count - 1) * spacing','''        let total = 6 * width + 5 * spacing
        if let mirror = barGroup as? CAReplicatorLayer {
            mirror.instanceCount = 2
            mirror.instanceTransform = CATransform3DScale(CATransform3DMakeTranslation(total, 0, 0), -1, 1, 1)
        }
        if MeterVariant.path {
            stroke.frame = CGRect(x: 0, y: 0, width: total, height: 20)
            stroke.lineWidth = width
            drawMeter(duration: 0)
        }''')
edit(view,'    private func layoutBars() {', '''    private func drawMeter(duration: CFTimeInterval) {
        let path = CGMutablePath()
        let width: CGFloat = isIsland ? 2.5 : 2
        for (index, height) in (isIsland ? Self.islandBars : Self.miniBars).enumerated() {
            let h = max(0.0001, ((isIsland ? 3.0 : 2.0) + level * height - width) / 2.0)
            let x = CGFloat(index) * (width + 2) + width / 2
            path.move(to: CGPoint(x: x, y: 10 - h))
            path.addLine(to: CGPoint(x: x, y: 10 + h))
        }
        if duration > 0 {
            let step = CABasicAnimation(keyPath: "path")
            step.fromValue = stroke.presentation()?.path ?? stroke.path
            step.toValue = path
            step.duration = duration
            step.timingFunction = CAMediaTimingFunction(name: .linear)
            stroke.add(step, forKey: "path")
        }
        stroke.path = path
    }

    private func layoutBars() {''')
