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
