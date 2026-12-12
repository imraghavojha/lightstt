extension RecordingHUDView {
    static func probe() async {
        let size = NSRect(x: 100, y: 100, width: 400, height: 160)
        let screen = NSPanel(
            contentRect: size, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
            defer: false)
        let view = RecordingHUDView(frame: size)
        screen.contentView = view
        screen.animationBehavior = .none
        screen.orderFrontRegardless()
        view.apply(state: "recording", message: "", copied: false, appearing: true)
        func path(_ ms: UInt64) async -> Int {
            try! await Task.sleep(nanoseconds: ms * 1_000_000)
            guard let height = view.stroke.presentation()?.path?.boundingBoxOfPath.height else {
                return -1
            }
            return Int((height / 14 * 1000).rounded())
        }
        let a = await path(450)
        _ = view.motion.update(1, scale: 2, island: false)
        view.drawMeter(duration: 0.48)
        let b = await path(155)
        let c = await path(145)
        let d = await path(330)
        _ = view.motion.update(0, scale: 2, island: false)
        view.drawMeter(duration: 0.24)
        let e = await path(365)
        var proof = [a, b, c, d, e]
        if ProcessInfo.processInfo.environment["TWEEN_STUDY"] == "transaction" {
            for _ in 0..<3 { _ = view.motion.update(0, scale: 2, island: false) }
            view.drawMeter(duration: 0.48)
            let from = await path(175)
            _ = view.motion.update(1, scale: 2, island: false)
            view.drawMeter(duration: 0.48)
            let early = await path(42)
            let mid = await path(230)
            let end = await path(430)
            proof += [from, early, mid, end]
        }
        print("LAB animation", proof)
        screen.orderOut(nil)
    }
}
