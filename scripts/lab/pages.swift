import SwiftUI

@_silgen_name("growth_snapshot") private func snapshot()
private struct PreferencesProbe: View {
    @AppStorage("theme") var a = "Auto"
    @AppStorage("soundVolume") var b = 0.8
    @AppStorage("modelIdleTimeoutSeconds") var c = 300
    @AppStorage("mouseShortcut") var d = -1
    var body: some View { Text(a + String(b) + String(c) + String(d)) }
}
private struct PageSwitch: View {
    @ObservedObject var controller: AppController
    let observe: Bool
    var body: some View {
        switch controller.settingsSelection {
        case "Models": label(1)
        case "Configuration": label(2)
        case "Sound": label(3)
        default: label(4)
        }
    }
    @ViewBuilder func label(_ id: Int) -> some View {
        if observe { PreferencesProbe() } else { Text(String(id)) }
    }
}

@MainActor enum PageRetention {
    static var mode = 0

    static func content(_ app: AppController) -> AnyView {
        let root = SettingsView(controller: app)
        switch mode {
        case 14: return AnyView(root.ignoresSafeArea())
        case 15, 16: return AnyView(PageSwitch(controller: app, observe: mode == 16))
        case 1: return AnyView(EmptyView())
        case 2: return AnyView(Text("Sample"))
        case 3: return AnyView(root.header)
        case 4: return AnyView(root.sidebar)
        case 5: return AnyView(ModelsPageView(controller: app, deleting: .constant(nil)))
        case 6: return AnyView(ConfigurationPageView(controller: app))
        case 7: return AnyView(SoundPageView(controller: app))
        case 8: return AnyView(LibraryPageView(controller: app))
        default: return AnyView(root.ignoresSafeArea())
        }
    }
    static func pause(_ ms: UInt64) async { try! await Task.sleep(nanoseconds: ms * 1_000_000) }
    static func run(_ app: AppController, _ menu: MenuBarController) async {
        await pause(600)
        let pages = ["Models", "Configuration", "Sound", "Library"]
        for phase in [13, 14, 15, 16, 14, 13, 0] {
            mode = phase
            app.selectSettings(pages[max(0, (phase - 9) % 4)])
            await pause(260)
            for i in 1...60 {
                if phase == 0 {
                    menu.rebuildProbe()
                    await pause(12)
                } else {
                    if phase != 14 || i == 1 { menu.openSettingsWindow() }
                    await pause(80)
                    let w = menu.probeWindow
                    precondition(w.isVisible && w.contentView != nil)
                    if phase >= 13 {
                        for page in pages {
                            app.selectSettings(page)
                            await pause(70)
                            w.displayIfNeeded()
                            precondition(app.settingsSelection == page && w.isVisible)
                        }
                    }
                    if phase != 14 || i == 60 { w.performClose(nil) }
                    await pause(90)
                    precondition(w.isVisible == (phase == 14 && i != 60))
                }
                if i % 10 == 0 {
                    await pause(460)
                    print("PAGES", phase, i)
                    snapshot()
                    fflush(stdout)
                    if i == 60 || i == 20 {
                        let began = ProcessInfo.processInfo.systemUptime
                        while !FileManager.default.fileExists(atPath: "sampled") {
                            precondition(ProcessInfo.processInfo.systemUptime - began < 50)
                            await pause(60)
                        }
                        try! FileManager.default.removeItem(atPath: "sampled")
                    }
                }
            }
        }
        menu.endProbe()
    }
}
