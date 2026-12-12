
@MainActor enum MeterVariant {
    static let name = ProcessInfo.processInfo.environment["STUDY"]!
    static let mark = name != "stock"
    static let lazyViews = name != "stock"
    static let lean = !["stock", "both"].contains(name)
    static let host = ["host","hostpath","hostmirror"].contains(name)
    static let path = ["path","hostpath"].contains(name)
    static let mirror = ["mirror","hostmirror"].contains(name)
    static var samples = 0

    static func glyph(_ name: String, _ size: CGFloat, _ color: NSColor, _ template: Bool) -> NSImage {
        let width = floor(size * (name == "waveform" ? 1.18 : 1))
        let image = NSImage(size: NSSize(width: width, height: width), flipped: false) { rect in
            color.setFill()
            color.setStroke()
            let unit = rect.width / 18
            let line = NSBezierPath()
            line.lineWidth = unit * 2.05
            line.lineCapStyle = .round
            line.lineJoinStyle = .round
            if name == "waveform" {
                for (i, value) in [6.0, 11.0, 16.0, 9.0, 5.0].enumerated() {
                    let x = (1.8 + 3.6 * CGFloat(i))*unit
                    line.move(to: .init(x:x,y:unit*(10-value/2)))
                    line.line(to: .init(x:x,y:unit*(8+value/2)))
                }
            } else if name == "xmark" {
                line.move(to: .init(x:2*unit,y:2*unit))
                line.line(to: .init(x:16*unit,y:16*unit))
                line.move(to: .init(x:16*unit,y:2*unit))
                line.line(to: .init(x:2*unit,y:16*unit))
                line.lineWidth = unit * 2.8
            } else {
                line.move(to: .init(x:2*unit,y:9*unit))
                line.line(to: .init(x:7*unit,y:4*unit))
                line.line(to: .init(x:16*unit,y:15*unit))
            }
            line.stroke()
            return true
        }
        image.isTemplate = template
        if template { image.accessibilityDescription = "LightTTS" }
        return image
    }
}

extension MenuBarController {
    func sampleMeter() async {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        precondition(ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] != nil)
        func stage(_ label: String) {
            print("PHASE", label, MeterVariant.samples)
            fflush(stdout)
        }
        func pause(_ ms: UInt64) async { try! await Task.sleep(nanoseconds:ms*1_000_000) }
        await pause(350)
        stage("ready")
        let t = DispatchTime.now().uptimeNanoseconds
        app.start()
        precondition(app.state == "recording" && app.recordingPanelVisible)
        let dt = Double(DispatchTime.now().uptimeNanoseconds - t) / 1e6
        print("START",dt)
        stage("opened")
        await pause(6300)
        stage("meter")
        precondition(MeterVariant.samples >= 90)
        app.cancel()
        await pause(320)
        stage("cancel")
        for i in 0..<24 {
            app.showPreviewState("starting")
            app.showPreviewState("recording")
            app.showPreviewState("processing")
            await pause(38)
            app.cancel()
            await pause(30)
            precondition(app.state == "idle" && !app.recordingPanelVisible)
            if i == 0 { stage("processed") }
        }
        stage("repeat")
        app.showPreviewState("error")
        await pause(170)
        precondition(app.recordingPanelVisible)
        app.cancel()
        await pause(240)
        stage("error")
        menuNeedsUpdate(menu)
        precondition(menu.numberOfItems > 0)
        await pause(130)
        stage("menu")
        await pause(80)
        exit(0)
    }
}
