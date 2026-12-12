import SwiftUI
import AppKit
import AVFoundation
import ApplicationServices
import ServiceManagement
import LightTTSCore

extension SettingsView {
    var header: some View {
        StatusHeader(
            title: controller.settingsSelection, dark: dark, signal: controller.signalLabel,
            devices: devices, selectedInput: selectedInput)
    }
}

/// Only the input label and microphone menu change as sound starts and stops.
/// Redrawing the whole SwiftUI settings tree for each meter transition is costly.
@MainActor final class MicrophoneLabel: ObservableObject {
    @Published var value: String?
}

private struct StatusHeader: View {
    let title: String
    let dark: Bool
    @ObservedObject var signal: MicrophoneLabel
    @ObservedObject var devices: InputCatalogue
    let selectedInput: String

    var body: some View {
        let choices = devices.choices(for: selectedInput)
        HStack {
            Text(title).font(.system(size: 13, weight: .bold))
            Spacer()
            if let status = signal.value {
                Text(status).font(.caption).lineLimit(1).accessibilityIdentifier(
                    "lighttts.inputStatus")
            }
            Menu {
                let selected = selectedInput
                if let status = signal.value {
                    Text(status)
                    Text("Changes apply to the next recording")
                    Divider()
                }
                ForEach(choices, id: \.id) { device in
                    Button {
                        InputSelection.current = device.id
                    } label: {
                        if device.id == selected {
                            Label(device.name, systemImage: "checkmark")
                        } else {
                            Text(device.name)
                        }
                    }
                }
            } label: {
                Image(systemName: "laptopcomputer").font(.system(size: 14)).foregroundStyle(
                    .secondary)
            }.menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 28, height: 28)
                .background(
                    LinearGradient(
                        colors: dark
                            ? [Color(white: 0.29), Color(white: 0.22)]
                            : [Color(white: 0.99), Color(white: 0.92)], startPoint: .top,
                        endPoint: .bottom), in: Circle()
                ).overlay(Circle().stroke(Color.primary.opacity(0.16), lineWidth: 0.5)).offset(x: 6)
                .help("Select microphone")
                .accessibilityLabel("Select microphone")
                .accessibilityValue(Text(choices.first { $0.id == selectedInput }?.name ?? ""))
                .accessibilityIdentifier("lighttts.microphone")
        }.padding(.horizontal, 16).frame(height: 48).background(
            Color(
                nsColor: dark
                    ? NSColor(srgbRed: 43 / 255, green: 48 / 255, blue: 53 / 255, alpha: 1)
                    : NSColor(srgbRed: 0.95, green: 0.95, blue: 0.95, alpha: 1))
        ).zIndex(1)
    }
}
