import SwiftUI

extension ConfigurationPageView {
    var applicationCard: some View {
        SettingsCard {
            ConfigurationApplicationRow(
                title: "Launch on login", help: "Open LightTTS when you log in"
            ) {
                LoginSwitch(setting: controller.login)
            }
            PageRule()
            ConfigurationApplicationRow(
                title: "Keep recordings for", help: "Automatically remove older recordings"
            ) { RetentionPopup(selection: retentionBinding) }
        }
    }
}

private struct LoginSwitch: View {
    @ObservedObject var setting: LoginSetting

    var body: some View {
        Toggle("", isOn: Binding(get: { setting.enabled == true }, set: setting.set))
            .labelsHidden().toggleStyle(ReferenceSwitchStyle(label: "Launch on login"))
            .disabled(setting.enabled == nil || setting.changing)
            .onAppear { setting.refresh() }
            .onReceive(
                NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            ) { _ in
                setting.refresh()
            }
    }
}
