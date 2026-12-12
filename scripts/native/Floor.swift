import AppKit

/// Process controls only. Each entry is in the same AppKit event loop, with no
/// polling or scheduled job during the idle interval.
@MainActor
private final class Control: NSObject, NSApplicationDelegate {
    var item: NSStatusItem?
    var panel: NSPanel?
    let policy = CommandLine.arguments[1]
    private var ordinal = 0

    static var drawn: NSImage {
        let mark = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.setFill()
            for (index, height) in [5, 11, 16, 9, 5].enumerated() {
                let rect = NSRect(x: CGFloat(index) * 3.5 + 1.9, y: 9 - CGFloat(height)/2,
                                  width: 1.8, height: CGFloat(height))
                NSBezierPath(roundedRect: rect, xRadius: 0.9, yRadius: 0.9).fill()
            }
            return true
        }
        mark.isTemplate = true
        mark.accessibilityDescription = "Recorder"
        return mark
    }

    static var symbol: NSImage {
        let image = NSImage(systemSymbolName: "waveform", accessibilityDescription: "Recorder")!
            .withSymbolConfiguration(.init(pointSize: 15, weight: .semibold))!
        image.isTemplate = true
        return image
    }

    func applicationDidFinishLaunching(_ notification: Notification) { next() }

    func next() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { [self] in
            report()
            ordinal += 1
            switch ordinal {
            case 1:
                if policy != "app" {
                    let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
                    status.button?.image = policy.contains("drawn") ? Self.drawn : Self.symbol
                    precondition(status.button?.image != nil)
                    item = status
                }
            case 2:
                if policy.contains("panel") {
                    let p = NSPanel(contentRect: NSRect(x: 40, y: 40, width: 400, height: 160),
                                    styleMask: [.nonactivatingPanel, .borderless], backing: .buffered,
                                    defer: true)
                    p.animationBehavior = .none
                    p.isOpaque = false
                    p.backgroundColor = .clear
                    p.hasShadow = false
                    p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
                    let view = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 160))
                    view.wantsLayer = true
                    let content = CALayer()
                    content.backgroundColor = NSColor.black.cgColor
                    content.frame = CGRect(x: 120, y: 50, width: 160, height: 40)
                    content.cornerRadius = 18
                    view.layer!.addSublayer(content)
                    for bar in 0..<6 {
                        let strip = CALayer()
                        strip.backgroundColor = .white
                        strip.frame = CGRect(x: 55 + 7 * bar, y: 6 + bar, width: 4, height: 24 - 2 * bar)
                        content.addSublayer(strip)
                    }
                    p.contentView = view
                    p.orderFrontRegardless()
                    p.display()
                    panel = p
                    precondition(p.isVisible)
                }
            case 3: panel?.orderOut(nil)
            case 4: return
            default: preconditionFailure()
            }
            next()
        }
    }

    func report() {
        print("phase", ordinal)
        fflush(stdout)
    }
}

@main
struct Run {
    @MainActor static func main() {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        NSApplication.shared.setActivationPolicy(.accessory)
        let control = Control()
        NSApp.delegate = control
        withExtendedLifetime(control) { NSApp.run() }
    }
}
