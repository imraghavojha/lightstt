import SwiftUI
import AppKit
import AVFoundation
import ApplicationServices

@MainActor
final class PermissionStatus: ObservableObject {
    @Published var accessibility = AXIsProcessTrusted()
    @Published var microphone = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
    @Published private(set) var automation: [Row] = []

    struct Row: Equatable {
        let name: String
        let status: String
    }

    // Only one permission sweep and one pending, most recent player list.
    // A new request invalidates old readbacks even across hide and reopen.
    private var generation: UInt64 = 0
    private var checking = false
    private var pending: [(String, String)] = []
    private let probe: PlayerPermissionProbe

    init(probe: PlayerPermissionProbe = AutomationPlayers.permission) {
        self.probe = probe
    }

    func refresh(_ players: [(String, String)]) {
        generation &+= 1
        pending = players
        let labels = players.map { Row(name: $0.0, status: "Checking…") }
        if automation != labels { automation = labels }
        next()
    }

    private func next() {
        guard !checking, !pending.isEmpty else { return }
        checking = true
        let players = pending
        let revision = generation
        pending.removeAll()
        DispatchQueue.global(qos: .utility).async { [weak self, probe] in
            let results = players.map { name, player in
                let status: String
                switch probe.check(player) {
                case .allowed: status = "Allowed"
                case .notRequested: status = "Not yet requested"
                case .denied: status = "Not allowed"
                case .unavailable: status = "Could not verify"
                }
                return Row(name: name, status: status)
            }
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                if revision == self.generation { self.automation = results }
                self.checking = false
                self.next()
            }
        }
    }
}

@MainActor
struct PermissionsCard: View {
    @ObservedObject var controller: AppController
    @StateObject private var status = PermissionStatus()
    @AppStorage("recordingSound") private var recordingSound = "Pause"
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Permissions").font(.system(size: 13, weight: .medium)).padding(.bottom, 9)
            SettingsCard {
                row("Microphone", granted: status.microphone, pane: "Privacy_Microphone")
                Divider()
                row("Accessibility", granted: status.accessibility, pane: "Privacy_Accessibility")
                if recordingSound == "Pause" {
                    Divider()
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Automation (pause music)")
                            Text(
                                status.automation.isEmpty
                                    ? "No supported players running"
                                    : status.automation.map { "\($0.name): \($0.status)" }.joined(
                                        separator: " · ")
                            )
                            .foregroundStyle(.secondary).font(.system(size: 11))
                        }
                        Spacer()
                        Button("Grant") { AutomationPlayers.requestRunning() }.controlSize(.small)
                        Button("Open Settings") {
                            if let url = URL(
                                string:
                                    "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation"
                            ) {
                                NSWorkspace.shared.open(url)
                            }
                        }.controlSize(.small)
                    }.frame(minHeight: 44)
                }
            }
        }.padding(.bottom, 18)
            .onAppear { refresh() }
            .onDisappear { status.refresh([]) }
            .onReceive(NotificationCenter.default.publisher(for: .automationPermissionChanged)) {
                _ in refresh()
            }
            .onChange(of: recordingSound) { _ in refresh() }
            .onReceive(
                NSWorkspace.shared.notificationCenter.publisher(
                    for: NSWorkspace.didLaunchApplicationNotification)
            ) { playerChanged($0) }
            .onReceive(
                NSWorkspace.shared.notificationCenter.publisher(
                    for: NSWorkspace.didTerminateApplicationNotification)
            ) { playerChanged($0) }
            .onReceive(
                NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            ) { _ in refresh() }
    }
    private func playerChanged(_ note: Notification) {
        guard recordingSound == "Pause",
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
            let bundle = app.bundleIdentifier,
            AutomationPlayers.supported.contains(where: { $0.1 == bundle })
        else { return }
        refreshPlayers()
    }

    private func refreshPlayers() {
        guard recordingSound == "Pause" else {
            status.refresh([])
            return
        }
        status.refresh(
            AutomationPlayers.supported.reversed().filter {
                !NSRunningApplication.runningApplications(withBundleIdentifier: $0.1).isEmpty
            })
    }

    private func refresh() {
        let access = AXIsProcessTrusted()
        if access != status.accessibility {
            status.accessibility = access
            controller.installHotkey()
        }
        let mic = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        if mic != status.microphone { status.microphone = mic }
        refreshPlayers()
    }

    private func row(_ title: String, granted: Bool, pane: String) -> some View {
        HStack {
            Circle().fill(granted ? Color.green : Color.red).frame(width: 8, height: 8)
            Text(title)
            Spacer()
            Text(granted ? "Granted" : "Not granted").foregroundStyle(.secondary).font(
                .system(size: 11))
            Button(granted ? "Open Settings" : "Grant") {
                if pane == "Privacy_Microphone"
                    && AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined
                {
                    Task { _ = await AVCaptureDevice.requestAccess(for: .audio) }
                }
                if let url = URL(
                    string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")
                {
                    NSWorkspace.shared.open(url)
                }
            }.controlSize(.small)
        }.frame(height: 44)
    }
}
