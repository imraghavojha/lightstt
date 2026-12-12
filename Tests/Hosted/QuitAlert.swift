import AppKit
import Foundation
import LightTTSCore
import LightTTSRuntime

enum LaunchTrace { static func mark(_ text: String) {} }

/// A standalone AppKit main loop. Only the receiver of the three real buttons
/// is scripted. No replacement for the delegate's modal loop, quit response,
/// archive, async barrier or failure policy.
@main @MainActor
final class QuitAlert: NSObject {
    private let controller = AppController()
    private lazy var delegate = AppDelegate(controller: controller)
    private var phase = 0
    private let discard = CommandLine.arguments.contains("--discard")
    private lazy var take = HistoryEntry(text: "fixture", date: Date())
    private let signal: [Float] = [0, 0.5, -0.25, 0.125, 0]
    private let fm = FileManager.default
    private var folder: URL { controller.historyURL.deletingLastPathComponent() }
    private var obstruction: URL { folder.appendingPathComponent("Recordings") }
    private weak var shown: NSWindow?

    static func main() throws {
        precondition(
            CommandLine.arguments.contains("--ui-fixture")
                && ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        let app = NSApplication.shared
        let test = QuitAlert()
        app.delegate = test.delegate
        NotificationCenter.default.addObserver(
            test, selector: #selector(finishing), name: NSApplication.willTerminateNotification,
            object: app)
        let monitor = Timer(
            timeInterval: 0.05, target: test, selector: #selector(advance), userInfo: nil,
            repeats: true)
        RunLoop.main.add(monitor, forMode: .default)
        RunLoop.main.add(monitor, forMode: .modalPanel)
        DispatchQueue.global().asyncAfter(deadline: .now() + 35) { exit(93) }
        withExtendedLifetime(test) { app.run() }
        exit(94)
    }
    func note(_ step: Int) {
        print("LAB quit.action", [discard ? 1 : 0, phase, step])
        fflush(stdout)
    }
    func buttons(_ v: NSView) -> [NSButton] {
        let here = (v as? NSButton).map { [$0] } ?? []
        return here + v.subviews.flatMap(buttons)
    }
    @objc func advance() {
        if phase == 0 {
            // Fixtures are dated as they load on another queue. Start this
            // recording after all three, just as a fourth Library item.
            guard controller.history.count == 3 else { return }
            note(0)
            precondition(
                folder.lastPathComponent == "LightTTS-Fixture"
                    && !fm.fileExists(atPath: folder.path))
            try! fm.createDirectory(at: folder, withIntermediateDirectories: true)
            try! Data([1]).write(to: obstruction)
            controller.recordings.commit(take, samples: signal)
            precondition(controller.history.count == 4 && controller.history.first?.id == take.id)
            phase = 1
            note(1)
            // The firing timer may be excluded from nested loops until it returns.
            RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
            return
        }
        guard let window = NSApp.modalWindow, window.isVisible, window !== shown else { return }
        shown = window
        let all = buttons(window.contentView!)
        func button(_ label: String) -> NSButton {
            let found = all.filter {
                $0.title == label && !$0.isHiddenOrHasHiddenAncestor && $0.isEnabled
            }
            precondition(found.count == 1)
            return found[0]
        }
        let cancel = button("Cancel Quit")
        let retry = button("Retry Saving")
        let lose = button("Quit Without Saving")
        precondition(cancel.keyEquivalent == "\u{1b}" && lose.hasDestructiveAction)
        precondition(controller.recordings.needsRetry)
        switch phase {
        case 1:
            phase = 2
            note(2)
            cancel.performClick(nil)
            RunLoop.main.perform(inModes: [.default]) { [self] in
                MainActor.assumeIsolated {
                    precondition(controller.recordings.needsRetry && NSApp.modalWindow == nil)
                    phase = 3
                    note(3)
                    NSApp.terminate(nil)
                }
            }
        case 3:
            phase = 4
            note(4)
            retry.performClick(nil)
        case 4:
            phase = 5
            try! fm.moveItem(at: obstruction, to: folder.appendingPathComponent("reconnected"))
            note(discard ? 6 : 5)
            (discard ? lose : retry).performClick(nil)
        default: preconditionFailure("Unexpected modal")
        }
    }

    @objc func finishing() {
        precondition(phase == 5)
        if discard {
            precondition(
                !fm.fileExists(atPath: controller.historyURL.path)
                    && !fm.fileExists(atPath: obstruction.path),
                "Discard authorized a write after the volume recovered")
        } else {
            let rows = try! JSONDecoder().decode(
                [HistoryEntry].self, from: Data(contentsOf: controller.historyURL))
            precondition(rows.count == 4 && rows.first?.id == take.id)
            let samples = try! AudioFileReader.read(controller.historyAudioURL(rows[0])!)
            precondition(samples == signal)
        }
        // macOS can reuse the per-user temp directory for both processes
        // regardless of TMPDIR. Retire only the fresh tree we created above.
        try! fm.moveItem(
            at: folder,
            to: folder.deletingLastPathComponent()
                .appendingPathComponent(UUID().uuidString))
        note(7)
    }
}
