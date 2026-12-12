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
    let probe: Int
    var body: some View {
        switch controller.settingsSelection {
        case "Models": label(1)
        case "Configuration": label(2)
        case "Sound": label(3)
        default: label(4)
        }
    }
    private func widget(_ n: Int, title: String) -> AnyView {
        let text = Text(title)
        let button = Button(title) {}
        switch n {
        case 16: return AnyView(PreferencesProbe())
        case 17: return AnyView(button)
        case 18: return AnyView(text.help("Example"))
        case 19: return AnyView(text.onHover { _ in })
        case 20: return AnyView(Image(systemName: "waveform"))
        case 21:
            return AnyView(
                text.foregroundStyle(.secondary).background(Color(nsColor: .controlColor)))
        case 22: return AnyView(button.buttonStyle(.responsive))
        case 23: return AnyView(TextField("Edit", text: .constant(title)))
        case 24: return AnyView(Menu(title) { button })
        case 25: return AnyView(ScrollView { text }.frame(height: 60))
        case 26: return AnyView(text.font(.system(size: 14, weight: .medium)))
        case 27:
            return AnyView(
                text.background(.black, in: RoundedRectangle(cornerRadius: 5)).shadow(radius: 1))
        case 28: return AnyView(Toggle(title, isOn: .constant(true)))
        case 29: return AnyView(text.contextMenu { button })
        case 30: return AnyView(text.accessibilityLabel("Label").accessibilityValue("Value"))
        case 31: return AnyView(text.gesture(DragGesture().onChanged { _ in }))
        default: return AnyView(text)
        }
    }
    @ViewBuilder func label(_ id: Int) -> some View {
        VStack {
            ForEach(0..<5) { index in
                widget(probe, title: String(index + id * 10))
            }
        }
    }
}

@MainActor enum PageRetention {
    static var mode = 0

    static func content(_ app: AppController) -> AnyView {
        let root = SettingsView(controller: app)
        switch mode {
        case 14: return AnyView(root.ignoresSafeArea())
        case 15...31: return AnyView(PageSwitch(controller: app, probe: mode))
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
        for phase in [13] + Array(15...31) + [13, 0] {
            mode = phase
            app.selectSettings(pages[max(0, (phase - 9) % 4)])
            await pause(260)
            for i in 1...30 {
                if phase == 0 {
                    menu.rebuildProbe()
                    await pause(12)
                } else {
                    if i == 1 { menu.openSettingsWindow() }
                    await pause(12)
                    let w = menu.probeWindow
                    precondition(w.isVisible && w.contentView != nil)
                    if phase >= 13 {
                        for page in pages {
                            app.selectSettings(page)
                            await pause(phase == 13 ? 85 : 28)
                            w.displayIfNeeded()
                            precondition(app.settingsSelection == page && w.isVisible)
                        }
                    }
                    if i == 30 { w.performClose(nil) }
                    await pause(12)
                    precondition(w.isVisible == (i != 30))
                }
                if i % 5 == 0 {
                    await pause(311)
                    print("PAGES", phase, i)
                    snapshot()
                    fflush(stdout)
                    if i == 25 || i == 5 {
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
