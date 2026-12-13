import AppKit
import SwiftUI

@MainActor struct TraceControls: View {
    @ObservedObject private var owner = LocalTracing.shared
    @State private var confirmErase = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(
                LocalTracing.diagnosticBuild
                    ? (owner.enabled ? "Local tracing is on" : "Local tracing is off")
                    : "Saved diagnostic traces"
            )
            .font(.headline)
            Text(
                "Up to 32 MiB on this Mac. Includes activity times and resource use. Excludes audio, text, device names and file paths."
            )
            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                if LocalTracing.diagnosticBuild {
                    Button(owner.enabled ? "Stop tracing" : "Start tracing") {
                        if owner.enabled { owner.stop() } else { owner.start() }
                    }.disabled(!owner.enabled && owner.busy)
                }
                Button("Export trace…") {
                    let panel = NSSavePanel()
                    panel.nameFieldStringValue =
                        "LightTTS-trace-\(Int(Date().timeIntervalSince1970)).jsonl"
                    panel.message =
                        "Choose a new filename in a local folder. Activity times may be private."
                    panel.begin { response in
                        if response == .OK, let url = panel.url { owner.export(to: url) }
                    }
                }.disabled(owner.busy)
                Button("Erase traces…", role: .destructive) { confirmErase = true }
                    .disabled(owner.busy)
            }.controlSize(.small)
            if !owner.status.isEmpty {
                Text(owner.status).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Divider().padding(.vertical, 4)
        }.onAppear { owner.refresh() }
            .alert("Stop tracing and erase local trace files?", isPresented: $confirmErase) {
                Button("Cancel", role: .cancel) {}
                Button("Erase traces", role: .destructive) { owner.erase() }
            } message: {
                Text("Recordings, history, settings and previously exported files will be kept.")
            }
    }
}
