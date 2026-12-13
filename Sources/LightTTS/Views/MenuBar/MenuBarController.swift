import AppKit
import AVFoundation
import LightTTSCore

/// The status item uses a native menu. A menu does not activate LightTTS, so opening it
/// never raises the Settings window, and the app being dictated into stays frontmost.
@MainActor final class MenuBarController: NSObject, NSMenuDelegate {
    private let app: AppController
    private let status: NSStatusItem
    private let menu = NSMenu()
    private lazy var settings = SettingsWindowPresenter(controller: app)
    private let inputs = InputCatalogue.shared
    init(app: AppController) {
        self.app = app
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        status.button?.image = Self.statusImage
        status.button?.target = self
        status.button?.action = #selector(statusClicked)
        status.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        menu.delegate = self
        menu.autoenablesItems = false
        if CommandLine.arguments.contains("--settings-window") { openSettingsWindow() }
    }

    static var statusImage: NSImage {
        RecordingGlyph.waveform.image(15, .black, template: true)
    }

    @objc private func statusClicked() {
        let event = NSApp.currentEvent
        if UserDefaults.standard.bool(forKey: "recordOnMenubarClick"), event?.type == .leftMouseDown, event?.modifierFlags.contains(.option) != true {
            app.toggleRecording()
            return
        }
        // Attach the menu only for this click so the record-on-click option keeps working.
        status.menu = menu
        status.button?.performClick(nil)
        status.menu = nil
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        inputs.presented()
        menu.removeAllItems()
        switch app.state {
        case "recording":
            menu.addItem(item("Stop Recording", detail: ShortcutButton.displayName(.toggle), action: #selector(toggleRecording)))
            menu.addItem(item("Cancel Recording", detail: ShortcutButton.displayName(.cancel), action: #selector(cancelRecording)))
        case "starting":
            menu.addItem(disabled("Starting…"))
            menu.addItem(item("Cancel Recording", detail: ShortcutButton.displayName(.cancel), action: #selector(cancelRecording)))
        case "loading", "processing":
            menu.addItem(disabled(app.state == "loading" ? "Loading model…" : "Transcribing…"))
            menu.addItem(item("Cancel", detail: ShortcutButton.displayName(.cancel), action: #selector(cancelRecording)))
        case "error":
            menu.addItem(item("Dismiss Error", detail: nil, action: #selector(cancelRecording)))
            menu.addItem(item("Start Recording", detail: ShortcutButton.displayName(.toggle), action: #selector(toggleRecording)))
        default:
            menu.addItem(item("Start Recording", detail: ShortcutButton.displayName(.toggle), action: #selector(toggleRecording)))
        }
        menu.addItem(.separator())
        menu.addItem(modelItem())
        menu.addItem(microphoneItem())
        menu.addItem(.separator())
        let settings = item("Settings…", detail: nil, action: #selector(openSettingsFromMenu))
        settings.keyEquivalent = ","
        menu.addItem(settings)
        menu.addItem(.separator())
        let quit = item("Quit LightTTS", detail: nil, action: #selector(quitApp))
        quit.keyEquivalent = "q"
        menu.addItem(quit)
    }

    private func modelItem() -> NSMenuItem {
        let selected = UserDefaults.standard.string(forKey: "selectedModel") ?? ModelDefaults.selectedModel
        let installed = app.models.filter { $0.id != app.library.removing && ModelStore.exists($0) }
        let current = installed.first { $0.id == selected }
        let parent = item("Model", detail: current?.name ?? "None", action: nil)
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        if installed.isEmpty {
            submenu.addItem(item("Download a Model…", detail: nil, action: #selector(openModelsSettings)))
        }
        for model in installed {
            let entry = item(model.name, detail: nil, action: #selector(selectModel(_:)))
            entry.representedObject = model.id
            entry.state = model.id == selected ? .on : .off
            submenu.addItem(entry)
        }
        parent.submenu = submenu
        return parent
    }

    private func microphoneItem() -> NSMenuItem {
        let selected = InputSelection.current
        let choices = inputs.choices(for: selected)
        let current = choices.first { $0.id == selected }
        let parent = item("Microphone", detail: current?.name ?? "Unavailable", action: nil)
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        if let status = app.inputStatus {
            submenu.addItem(disabled(status))
            submenu.addItem(disabled("Changes apply to the next recording"))
            submenu.addItem(.separator())
        }
        for device in choices {
            let entry = item(device.name, detail: nil, action: #selector(selectMicrophone(_:)))
            entry.representedObject = device.id
            entry.state = device.id == selected ? .on : .off
            submenu.addItem(entry)
        }
        parent.submenu = submenu
        return parent
    }

    private func item(_ title: String, detail: String?, action: Selector?) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
        entry.target = self
        if let detail, !detail.isEmpty {
            let font = NSFont.menuFont(ofSize: 0)
            let style = NSMutableParagraphStyle()
            style.tabStops = [NSTextTab(textAlignment: .right, location: 236)]
            let shown = detail.count > 24 ? String(detail.prefix(23)) + "…" : detail
            let text = NSMutableAttributedString(string: title + "\t", attributes: [.font: font, .paragraphStyle: style])
            text.append(NSAttributedString(string: shown, attributes: [.font: font, .paragraphStyle: style, .foregroundColor: NSColor.secondaryLabelColor]))
            entry.attributedTitle = text
            entry.toolTip = detail.count > 24 ? detail : nil
        }
        return entry
    }

    private func disabled(_ title: String) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        entry.isEnabled = false
        return entry
    }

    // MARK: Actions

    // The menu never activates LightTTS, so the app being dictated into keeps focus.
    @objc private func toggleRecording() { app.toggleRecording() }
    @objc private func cancelRecording() { app.cancel() }
    @objc private func openSettingsFromMenu() { openSettingsWindow() }
    // Goes through applicationShouldTerminate, which cancels any session, restores audio,
    // flushes history and stops the speech engine before exiting.
    @objc private func quitApp() {
        // terminateLater must let the delegate's MainActor cleanup task run. Entering
        // AppKit's modal termination loop from a dispatch callback can starve it.
        RunLoop.main.perform { MainActor.assumeIsolated { NSApp.terminate(nil) } }
    }
    @objc private func openModelsSettings() {
        app.selectSettings("Models")
        openSettingsWindow()
    }
    @objc private func selectModel(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        app.selectModel(id)
    }
    @objc private func selectMicrophone(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        InputSelection.current = id
    }

    func openSettingsWindow() {
        inputs.presented()
        settings.present()
    }
}

#if LIGHTTTS_EXERCISE
extension MenuBarController {
    var exerciseWindow: NSWindow? { settings.exerciseWindow }
    func exerciseMenu() -> NSMenu {
        menuNeedsUpdate(menu)
        return menu
    }
}
#endif
