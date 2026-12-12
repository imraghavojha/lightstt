import AppKit
import Foundation

@_silgen_name("counters")
private func counters(_ pid: Int32, _ values: UnsafeMutablePointer<UInt64>) -> Int32

@MainActor @main struct HUDCost {
    static var mode = 0
    static func measure() -> [Int] {
        var values = [UInt64](repeating: 0, count: 9)
        precondition(counters(getpid(), &values) == 0)
        values[0] = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) / 1000
        return values.map(Int.init)
    }
    static func pause(_ ms: Int) async { try! await Task.sleep(nanoseconds: UInt64(ms) * 1000000) }
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Task { @MainActor in
            let popup = PopupPresenter()
            await pause(200)
            // Repeated real window transitions. Test Mini, a clipboard
            // confirmation, Island and an interrupted recording separately.
            let cases = [0, 0, 1, 2, 0, 3, 0, 1, 0, 2, 3, 0, 0, 0, 1, 2, 0, 3, 0, 1, 0, 2, 3, 0]
            var id = 0
            var rounds = [0, 0, 0, 0]
            for which in cases {
                UserDefaults.standard.set(which == 2 ? "Island" : "Mini", forKey: "recordingWindow")
                let block = rounds[which]
                rounds[which] += 1
                let order = [0, 1, 7, 2, 6, 3, 5, 4].map { ($0 + block + 5) % 8 }
                for next in order {
                    mode = next
                    let start = measure()
                    popup.show(state: "starting", message: "", copiedToClipboard: false)
                    popup.refresh(state: "recording", message: "", copiedToClipboard: false)
                    popup.setSignal(.receiving)
                    popup.setLevel(0.32)
                    await pause(60)
                    precondition(popup.visible && popup.joinsSpaces && popup.transparent)
                    popup.refresh(state: "processing", message: "", copiedToClipboard: false)
                    await pause(110)
                    precondition(popup.validControls(true, island: which == 2))
                    let window = popup.keyNumber
                    let geometry = popup.frame
                    precondition(popup.onSpace)
                    let before = measure()
                    if mode & 2 == 0 { popup.hide() }
                    popup.show(
                        state: which == 3 ? "error" : "done",
                        message: which == 3 ? "Temporary problem" : "",
                        copiedToClipboard: which == 1)
                    let requested = measure()
                    await pause(70)
                    precondition(
                        popup.onSpace && popup.keyNumber == window && popup.frame == geometry)
                    precondition(popup.renderedLabel == (which == 3 ? "Temporary problem" : "Done"))
                    await pause(which == 1 ? 930 : 80)
                    precondition(
                        popup.visible && popup.validControls(which == 3, island: which == 2))
                    let visible = measure()
                    popup.hide(animated: true)
                    let hidden = measure()
                    precondition(!popup.visible)
                    let active = popup.outstanding
                    if mode & 1 != 0 && which != 2 { precondition(active == 0) }
                    await pause(560)
                    precondition(!popup.visible && popup.closed)
                    let end = measure()
                    func diff(_ i: Int) -> Int { end[i] - before[i] }
                    let row = [
                        id, which, mode, before[0] - start[0], requested[0] - before[0],
                        visible[0] - requested[0], hidden[0] - visible[0], end[0] - hidden[0],
                        diff(0), diff(1), diff(2), diff(3), end[4], end[6], active,
                        popup.outstanding,
                    ]
                    print("LAB hud.cost", row)
                    fflush(stdout)
                    id += 1
                }
            }
            precondition(id == 192)
            print("LAB hud.checked", id)
            fflush(stdout)
            NSApp.terminate(nil)
        }
        app.run()
    }
}
