// Appended to RecordingHUDView.swift in the disposable application only.
// The end values on a model layer alone cannot detect a missing animation.
extension RecordingHUDView {
    static func checkPresentation(island: Bool) async {
        let size = NSRect(x: 100, y: 100, width: 400, height: 160)
        let screen = NSPanel(
            contentRect: size, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
            defer: false)
        let view = RecordingHUDView(frame: size)
        if island {
            guard let metrics = IslandMetrics.current() else { return SpaceExercise.check(false) }
            view.setStyle(.island(metrics))
        }
        screen.contentView = view
        screen.animationBehavior = .none
        screen.orderFrontRegardless()
        defer { screen.orderOut(nil) }
        view.apply(state: "recording", message: "", copied: false, appearing: true)
        let peaks: [CGFloat] = island ? [5, 9, 13, 13, 9, 5] : [6, 10, 14, 14, 10, 6]
        let restingPath: CGFloat = island ? 0.5 : 0
        func sample(_ ms: UInt64) async -> [Int] {
            await SpaceExercise.pause(ms)
            guard let path = view.stroke.presentation()?.path else { return [] }
            var start = CGPoint.zero
            var values = [Int]()
            path.applyWithBlock { ptr in
                let element = ptr.pointee
                if element.type == .moveToPoint {
                    start = element.points[0]
                } else if element.type == .addLineToPoint, values.count < peaks.count {
                    let point = element.points[0]
                    let height = point.y - start.y
                    let ratio = (height - restingPath) / peaks[values.count]
                    values.append(Int((ratio * 1000).rounded()))
                }
            }
            return values
        }
        let before = await sample(450)
        _ = view.motion.update(1, scale: 2, island: island)
        view.drawMeter(duration: 0.48)
        let first = await sample(155)
        let next = await sample(145)
        let full = await sample(330)
        _ = view.motion.update(0, scale: 2, island: island)
        view.drawMeter(duration: 0.24)
        let release = await sample(365)
        for row in [before, first, next, full, release] {
            SpaceExercise.check(row.count == 6)
            print("LAB spaces.height", row[2])
            SpaceExercise.check(row.allSatisfy { abs($0 - row[2]) <= 1 })
        }
        SpaceExercise.check(before[0] == 0 && first[0] > 0 && next[0] > first[0])
        SpaceExercise.check(next[0] < 1000 && full[0] == 1000 && release[0] == 600)
    }
}
