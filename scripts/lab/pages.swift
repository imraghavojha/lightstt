import SwiftUI

@_silgen_name("growth_snapshot") private func snapshot()

@MainActor enum PageRetention {
    static func content(_ app: AppController) -> AnyView {
        AnyView(SettingsView(controller: app).ignoresSafeArea())
    }
    static func pause(_ ms: UInt64) async {
        try! await Task.sleep(nanoseconds: ms * 1_000_000)
    }
    static func require(_ value: Bool, _ code: Int) {
        if !value {
            print("PAGEFAULT", code)
            fflush(stdout)
            exit(41)
        }
    }
    static func click(_ w: NSWindow, row: Int) {
        let offset: Double = [75, 122, 157, 192][row]
        let hit = NSPoint(x: 84, y: w.frame.height - offset)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = NSEvent.mouseEvent(
                with: type, location: hit, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber,
                context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            NSApp.postEvent(event, atStart: false)
        }
    }
    static func run(_ app: AppController, _ menu: MenuBarController) async {
        await pause(500)
        let labels = ["Library", "Configuration", "Sound", "Models"]
        for phase in [0, 1, 2, 3, 4, 5, 1, 0] {
            let retire = phase >= 4
            let clickRows = phase % 2 == 1
            app.selectSettings("Sound")
            var visits = 0
            var reopen = [Int]()
            for i in 1...30 {
                if i == 1 || phase >= 2 {
                    let began = DispatchTime.now().uptimeNanoseconds
                    menu.openSettingsWindow()
                    let time = (DispatchTime.now().uptimeNanoseconds - began) / 1000
                    reopen.append(Int(time))
                    await pause(i == 1 ? 350 : 105)
                }
                let w = menu.probeWindow
                require(w.isVisible && w.contentView != nil, 1)
                for row in [3, 1, 2, 0] {
                    require(app.settingsSelection != labels[row], 2)
                    if clickRows {
                        click(w, row: row)
                    } else {
                        app.selectSettings(labels[row])
                    }
                    for _ in 0..<50 where app.settingsSelection != labels[row] { await pause(10) }
                    require(app.settingsSelection == labels[row], 10 + row)
                    await pause(85)
                    w.displayIfNeeded()
                    require(w.isVisible && app.settingsSelection == labels[row], 20 + row)
                    visits += 1
                }
                if i == 30 || phase >= 2 {
                    w.performClose(nil)
                    await pause(72)
                    require(!w.isVisible, 3)
                    if retire || i == 30 { menu.releaseProbe() }
                }
                if i % 5 == 0 {
                    await pause(300)
                    print("PAGES", phase, i, visits, reopen.reduce(0, +))
                    snapshot()
                    fflush(stdout)
                    if i == 5 || i == 25 || i == 30 {
                        for _ in 0..<800 {
                            if FileManager.default.fileExists(atPath: "sampled") { break }
                            await pause(55)
                        }
                        try! FileManager.default.removeItem(atPath: "sampled")
                    }
                }
            }
            require(visits == 120, 4)
        }
        menu.endProbe()
    }
}
