import AppKit
import LightTTSRuntime
import AVFoundation
import ApplicationServices
import Foundation

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    let controller: AppController
    private var hotkeyReady = false
    private var catalogReady = false
    private var terminating = false
    private let unsavedDecision: () -> HistoryLibrary.UnsavedDecision
    private let terminationReply: ((Bool) -> Void)?
    private var isUITest: Bool {
        let env = ProcessInfo.processInfo.environment
        return CommandLine.arguments.contains("--ui-fixture")
            || env["LIGHTTTS_UI_SHOT_STATE"] != nil || env["LIGHTTTS_UI_SHOT_MENU"] == "1"
            || env["LIGHTTTS_TEST_AUDIO"] != nil
    }
    private func writeReadyMarker() {
        guard hotkeyReady && catalogReady,
            let marker = ProcessInfo.processInfo.environment["LIGHTTTS_LAUNCH_MARKER"]
        else { return }
        try? Data("ready".utf8).write(to: URL(fileURLWithPath: marker), options: .atomic)
    }
    init(
        controller: AppController, terminationReply: ((Bool) -> Void)? = nil,
        unsavedDecision: (() -> HistoryLibrary.UnsavedDecision)? = nil
    ) {
        self.unsavedDecision = unsavedDecision ?? { UnsavedHistoryAlert.ask() }
        self.controller = controller
        self.terminationReply = terminationReply
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
            NSAppleEventManager.shared().setEventHandler(
                self, andSelector: #selector(openURL(_:withReplyEvent:)),
                forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL))
        #endif
        if isUITest || CommandLine.arguments.contains("--models-window") {
            hotkeyReady = true
            writeReadyMarker()
            return
        }
        hotkeyReady = controller.installHotkey()
        LaunchTrace.mark(hotkeyReady ? "hotkey-installed" : "hotkey-unavailable")
        writeReadyMarker()
    }
    func applicationDidBecomeActive(_ notification: Notification) {
        if !isUITest && !CommandLine.arguments.contains("--models-window") && AXIsProcessTrusted() {
            hotkeyReady = controller.ensureHotkey()
            writeReadyMarker()
        }
    }
    func catalogDidLoad() {
        Diagnostics.shared.trace(.modelCatalogReady, attempt: Diagnostics.outsideTake)
        catalogReady = true
        writeReadyMarker()
    }
    func applicationWillTerminate(_ notification: Notification) {
        if LocalTracing.diagnosticBuild { LocalTracing.shared.stop(shutdown: true) }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard !terminating else { return .terminateLater }
        terminating = true
        controller.beginQuit()
        Task {
            let quit = await controller.resolveQuit(onFailure: unsavedDecision)
            Diagnostics.shared.trace(quit ? .quitApproved : .quitAborted)
            terminating = false
            if let terminationReply {
                terminationReply(quit)
            } else {
                sender.reply(toApplicationShouldTerminate: quit)
            }
        }
        return .terminateLater
    }
    #if DEBUG
        @objc private func openURL(
            _ event: NSAppleEventDescriptor, withReplyEvent reply: NSAppleEventDescriptor
        ) {
            guard
                let value = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?
                    .stringValue, let url = URL(string: value), url.scheme == "lighttts",
                url.host == "toggle"
            else { return }
            controller.testURLToggle()
        }
    #endif
}
@main struct LightTTSApp {
    @MainActor static func main() {
        // The first AppKit event pool starts inside run(). Release temporary
        // objects used to create the menu and load preferences before that.
        guard let state = autoreleasepool(invoking: { prepare() }) else { return }
        withExtendedLifetime(state) { NSApplication.shared.run() }
    }
    @MainActor private static func prepare() -> (AppController, MenuBarController, AppDelegate)? {
        if let other = NSRunningApplication.runningApplications(
            withBundleIdentifier: "com.lighttts.app"
        ).first(where: {
            $0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated
        }) {
            other.activate(options: [.activateIgnoringOtherApps])
            return nil
        }
        LaunchTrace.mark("main-entry")
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        LaunchTrace.mark("appkit-ready")
        LocalTracing.launch()
        if let appearance = ProcessInfo.processInfo.environment["LIGHTTTS_UI_SHOT_APPEARANCE"] {
            app.appearance = NSAppearance(named: appearance == "light" ? .aqua : .darkAqua)
        }
        let controller = AppController()
        let menu = MenuBarController(app: controller)
        let delegate = AppDelegate(controller: controller)
        app.delegate = delegate
        controller.onCatalogReady = { [weak delegate, weak controller] in
            delegate?.catalogDidLoad()
            #if LIGHTTTS_EXERCISE
                if let controller {
                    Task { @MainActor in await HostedInteraction.exercise(controller, menu: menu) }
                }
            #elseif LIGHTTTS_LIVE
                if let controller { Task { @MainActor in await InputCost.run(controller) } }
            #endif
            if ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] != nil
                && ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUTOSTART"] == "1"
            {
                controller?.start()
                if let value = ProcessInfo.processInfo.environment[
                    "LIGHTTTS_TEST_AUTOSTOP_SECONDS"], let delay = Double(value), delay > 0
                {
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak controller] in
                        controller?.stop()
                    }
                }
            }
        }
        if let state = ProcessInfo.processInfo.environment["LIGHTTTS_UI_SHOT_STATE"] {
            controller.showPreviewState(state)
        }
        LaunchTrace.mark("status-item-created")
        if CommandLine.arguments.contains("--light-appearance") {
            app.appearance = NSAppearance(named: .aqua)
        }
        if CommandLine.arguments.contains("--dark-appearance") {
            app.appearance = NSAppearance(named: .darkAqua)
        }
        if CommandLine.arguments.contains("--models-window") {
            DispatchQueue.main.async {
                controller.settingsSelection = "Models"
                menu.openSettingsWindow()
            }
        } else if !CommandLine.arguments.contains("--ui-fixture")
            && ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] == nil
            && (!AXIsProcessTrusted()
                || AVCaptureDevice.authorizationStatus(for: .audio) != .authorized)
        {
            DispatchQueue.main.async {
                controller.settingsSelection = "Configuration"
                menu.openSettingsWindow()
            }
        }
        return (controller, menu, delegate)
    }
}

enum LaunchTrace {
    private static let enabled =
        ProcessInfo.processInfo.environment["LIGHTTTS_TEST_TRACE"] == "1"
        || ProcessInfo.processInfo.environment["LIGHTTTS_TRACE"] == "1"
    static func mark(_ stage: String) {
        if enabled { fputs("LightTTS trace: \(stage) mach=\(mach_absolute_time())\n", stderr) }
    }
}
