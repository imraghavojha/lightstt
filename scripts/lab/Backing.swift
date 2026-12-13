import AppKit
import Foundation

@_silgen_name("counters")
private func counters(_ pid: Int32, _ values: UnsafeMutablePointer<UInt64>) -> Int32

@main @MainActor enum Backing {
    static let mode = Int(CommandLine.arguments[1])!
    static var iteration = 0
    static func require(_ ok: Bool, _ code: Int) {
        if !ok {
            print("EXPECTED", [mode, iteration, code])
            fflush(stdout)
            exit(Int32(20 + code))
        }
    }
    static func pause(_ ms: Int) async {
        try! await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000)
    }
    static func measure() -> [Int] {
        var n = [UInt64](repeating: 0, count: 9)
        precondition(counters(getpid(), &n) == 0)
        n[0] = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) / 1000
        return n.map(Int.init)
    }
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Task { @MainActor in
            await pause(200)
            let popup = PopupPresenter()
            if CommandLine.arguments[2] == "2" {
                await animate(popup)
                NSApp.terminate(nil)
                return
            }
            for id in 0..<8 {
                iteration = id
                let island = id == 5 || id == 6
                UserDefaults.standard.set(island ? "Island" : "Mini", forKey: "recordingWindow")
                let before = measure()
                let begin = clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)
                popup.show(state: "starting", message: "", copiedToClipboard: false)
                popup.refresh(state: "recording", message: "", copiedToClipboard: false)
                popup.setSignal(.receiving)
                popup.setLevel(0.3)
                let end = Int((clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) - begin) / 1000)
                await pause(115)
                require(popup.visible, 1)
                require(popup.joinsSpaces, 2)
                require(popup.transparent, 3)
                require(popup.onSpace, 4)
                popup.view.verify(false, island)
                let active = measure()
                popup.refresh(state: "processing", message: "", copiedToClipboard: false)
                await pause(120)
                popup.view.verify(true, island)
                let processing = measure()
                let error = id == 4
                popup.hide()
                popup.show(
                    state: error ? "error" : "done", message: error ? "Oops" : "",
                    copiedToClipboard: id == 3)
                await pause(170)
                require(popup.visible, 5)
                require(popup.view.accessibilityLabel() == (error ? "Oops" : "Done"), 6)
                popup.view.verify(error, island)
                let finishing = measure()
                popup.hide(animated: true)
                require(!popup.visible, 7)
                await pause(island ? 600 : 300)
                require(popup.idle, 8)
                let after = measure()
                if CommandLine.arguments[2] == "0" {
                    let row = [
                        mode, id, end, active[0] - before[0], processing[0] - active[0],
                        finishing[0] - processing[0], after[0] - finishing[0], after[0] - before[0],
                        after[1] - before[1], after[2] - before[2], after[3] - before[3], before[4],
                        active[4], finishing[4], after[4], after[5], after[6],
                    ]
                    print(row)
                    fflush(stdout)
                } else if id == 1 || id == 5 {
                    await pictures(id, popup)
                }
            }
            NSApp.terminate(nil)
        }
        app.run()
    }
    /// Same level schedule and visibility transitions for every renderer.
    /// Include driver timer cost, track deadline misses and check layer motion.
    static func animate(_ popup: PopupPresenter) async {
        let clock = ContinuousClock()
        for island in [false, true] {
            UserDefaults.standard.set(island ? "Island" : "Mini", forKey: "recordingWindow")
            let start = measure()
            popup.show(state: "starting", message: "", copiedToClipboard: false)
            popup.refresh(state: "recording", message: "", copiedToClipboard: false)
            popup.setSignal(.receiving)
            await pause(450)
            let ready = measure()
            let startTime = clock.now
            var late = 0
            var moves = 0
            for tick in 0..<150 {
                let due = startTime + .milliseconds(tick * 100)
                try! await clock.sleep(until: due)
                if clock.now > due + .milliseconds(40) { late += 1 }
                popup.setLevel(Float((tick * 37) % 101) * 0.01)
                if popup.view.isMoving { moves += 1 }
            }
            try! await clock.sleep(until: startTime + .seconds(15))
            let active = measure()
            require(moves > 80, 20)
            require(popup.visible && popup.onSpace && popup.joinsSpaces && popup.transparent, 21)
            popup.view.verify(false, island)
            popup.refresh(state: "processing", message: "", copiedToClipboard: false)
            await pause(220)
            popup.view.verify(true, island)
            popup.refresh(state: "done", message: "", copiedToClipboard: false)
            await pause(520)
            popup.hide(animated: true)
            await pause(610)
            let end = measure()
            require(popup.idle, 22)
            let row = [
                mode, island ? 1 : 0, late, moves,
                ready[0] - start[0], active[0] - ready[0], end[0] - active[0], end[0] - start[0],
                active[1] - ready[1], active[2] - ready[2], active[3] - ready[3],
                start[4], active[4], end[4], end[5], end[6],
            ]
            print(row)
            fflush(stdout)
        }
    }

    static func pictures(_ id: Int, _ popup: PopupPresenter) async {
        let names = ["recording", "processing", "done", "done", "error"]
        for i in names.indices {
            popup.show(state: names[i], message: i == 4 ? "Oops" : "", copiedToClipboard: i == 3)
            await pause(390)
            let view = popup.view
            view.displayIfNeeded()
            let w = Int(view.bounds.width) * 2
            let h = Int(view.bounds.height) * 2
            var bytes = [UInt8](repeating: 0, count: w * h * 4)
            bytes.withUnsafeMutableBytes { ptr in
                let context = CGContext(
                    data: ptr.baseAddress, width: w, height: h, bitsPerComponent: 8,
                    bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                context.scaleBy(x: 2, y: 2)
                view.layer!.render(in: context)
            }
            let present = bytes.filter { $0 != 0 }.count
            require(present > 100, 9)
            let fingerprint = bytes.reduce(UInt64(1)) { ($0 &* 65599) ^ UInt64($1) }
            print([mode, id, i, w, h, present, Int(fingerprint >> 1)])
            fflush(stdout)
        }
        popup.hide()
    }
}
