import LightTTSRuntime
import AppKit
import SwiftUI
import AVFoundation
import ApplicationServices
import LightTTSCore

import ServiceManagement

import Darwin



@MainActor final class AppController: NSObject, ObservableObject, RecordingActions {
    @Published private var session = RecordingSession() {
        didSet {
            guard oldValue.stage != session.stage else { return }
            hotkey.setRecording(CancelRegistrationState.isActiveSession(state))
            modelSession.update(phase: session.phase)
            refreshHUD()
        }
    }
    var state: String { session.stage.rawValue }
    var snapshot: RecordingSnapshot { session.snapshot }
    private var generation: Int { session.generation }
    private lazy var router = RecordingTriggerRouter(recording: self, scheduler: NativeTranscriptionScheduler())
    @Published var settingsSelection = "Sound"
    private var previousSettingsSelection = "Sound"
    @Published var started = Date()
    @Published var message = "" { didSet { if oldValue != message { refreshHUD() } } }
    @Published var copiedToClipboard = false { didSet { if oldValue != copiedToClipboard { refreshHUD() } } }
    @Published var historySearch = ""
    @Published var historySearchVisible = false
    @Published var selectedHistory: HistoryEntry?
    @Published var showAdvanced = false
    @Published var historySegmented = false
    @Published var loginEnabled = false
    let library = ModelLibrary()
    var models: [Model] { library.models }
    var onCatalogReady: (() -> Void)?
    private lazy var modelSession = ModelSession(library: library) { [weak self] _ in
        // A speculative load can fail while the microphone is still open.
        // Preserve captured audio and retry once at Stop. Inference errors
        // propagate to the task that actually owns the recording.
        guard let self, self.state == "recording" else { return }
        self.message = "Speech engine unavailable. Will retry when you stop."
    }
    private var quitting = false

    @Published private(set) var inputStatus: String?
    private let input = InputSession(factory: NativeCaptureDriverFactory(), scheduler: NativeTranscriptionScheduler())
    private let audioDucking = AudioDuckingService(driver: NativeAudioDuckingDriver())
    private let insertionService = makeNativeInsertionService()
    private let isTestAudio = !(ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] ?? "").isEmpty

    private let popup = PopupPresenter()
    private var panelDeadline: Task<Void, Never>?
    var recordingPanelVisible: Bool { popup.visible }
    var recordingPanelTransparent: Bool { popup.transparent }
    var recordingPanelJoinsSpaces: Bool { popup.joinsSpaces }
    private let hotkey = HotkeyMonitor()
    private var processing: Task<Void, Never>?
    private var sessionAutoPaste = true
    private var testAudio: [Float]?
    private var defaultsObserver: NSObjectProtocol?
    private var recordingUsesPushToTalk = false
    private(set) lazy var recordings = HistoryLibrary(
        models: modelSession,
        recording: { [weak self] in self.map { CancelRegistrationState.isActiveSession($0.state) } ?? true },
        report: { [weak self] in self?.message = $0 },
        changed: { [weak self] in self?.objectWillChange.send() })
    var history: [HistoryEntry] { recordings.entries }
    var historyURL: URL { recordings.url }
    var historyMigration: Progress? { recordings.migration }
    var historyPreparationHook: (() -> Void)? {
        get { recordings.preparationHook }
        set { recordings.preparationHook = newValue }
    }
    var reprocessingHistoryID: UUID? { recordings.reprocessingID }
    var historyProcessingError: (id: UUID, message: String)? { recordings.processingError }
    func processHistoryAgain(_ item: HistoryEntry) { recordings.processAgain(item) }
    func deleteHistory(_ id: UUID) { recordings.delete(id) }
    func historyAudioURL(_ item: HistoryEntry) -> URL? { recordings.audioURL(item) }
    func changeHistoryFolder(_ destination: URL) throws {
        guard state == "idle" || state == "error" else {
            throw SpeechError.audio("Wait for the current recording to finish.")
        }
        try recordings.changeFolder(destination)
    }

    func refreshModelIdleTimeout() { modelSession.update(phase: session.phase) }
    override init() {
        super.init()
        library.onChange = { [weak self] in self?.objectWillChange.send() }
        library.onMessage = { [weak self] in self?.message = $0 }
        modelSession.update(phase: .idle)
        let historyURL = self.historyURL
        Task {
            let data = await Task.detached(priority: .utility) { () -> ([Model], [HistoryEntry]) in
                let catalog = (try? ModelCatalog.load()) ?? []
                let custom = UserDefaults.standard.data(forKey: "customModels").flatMap { try? JSONDecoder().decode([Model].self, from: $0) } ?? []
                return (catalog + custom, HistoryLibrary.load(from: historyURL))
            }.value

            guard !self.quitting else { return }
            self.library.installCatalog(data.0)
            self.recordings.install(data.1)
            if CommandLine.arguments.contains("--history-detail") { self.selectedHistory = self.history.first }
            LaunchTrace.mark("catalog-ready"); self.onCatalogReady?()
            if !CommandLine.arguments.contains("--ui-fixture") { self.modelSession.warmOnAC() }

            await ModelStore.refreshAppleStatus(); self.objectWillChange.send()

        }
        if UserDefaults.standard.string(forKey: "recordingWindow") == "Classic" { UserDefaults.standard.set("Mini", forKey: "recordingWindow") }
        if UserDefaults.standard.string(forKey: "recordingSound") == "Muffle" { UserDefaults.standard.set("Lower", forKey: "recordingSound") }
        popup.cancel = { [weak self] in self?.cancel() }
        popup.redisplay = { [weak self] in self?.showPanel() }
        defaultsObserver = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.state == "idle", ProcessInfo.processInfo.environment["LIGHTTTS_UI_SHOT_STATE"] == nil else { return }
                self.modelSession.update(phase: self.session.phase)
                self.popup.hide()
            }
        }
        NotificationCenter.default.addObserver(self, selector: #selector(shortcutsChanged), name: .shortcutsChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(shortcutCaptureChanged), name: .shortcutCaptureChanged, object: nil)
        if let index = CommandLine.arguments.firstIndex(of: "--settings-page"), CommandLine.arguments.indices.contains(index + 1) { settingsSelection = CommandLine.arguments[index + 1] }
        if isTestAudio { DistributedNotificationCenter.default().addObserver(self, selector: #selector(testAudioToggle(_:)), name: Notification.Name("com.lighttts.test.toggle.\(Bundle.main.bundleIdentifier ?? "app")"), object: nil) }
        #if DEBUG
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(testToggle(_:)), name: Notification.Name("com.lighttts.test.toggle.\(ProcessInfo.processInfo.processIdentifier)"), object: nil)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(testHIDShortcut(_:)), name: Notification.Name("com.lighttts.test.hid.\(ProcessInfo.processInfo.processIdentifier)"), object: nil)
        #endif
    }
    @objc private func shortcutsChanged() { if !ShortcutButton.isRecording && !MouseShortcutButton.isRecording { installHotkey() } }
    @objc private func shortcutCaptureChanged() { if ShortcutButton.isRecording || MouseShortcutButton.isRecording { hotkey.stop() } else { installHotkey() } }
    @objc private func testAudioToggle(_ notification: Notification) { if state == "recording" { stop() } else if state == "idle" { start() } }
    #if DEBUG
    func testURLToggle() { handleShortcut(true); handleShortcut(false) }
    @objc private func testToggle(_ notification: Notification) { testURLToggle() }
    @objc private func testHIDShortcut(_ notification: Notification) {
        let source = CGEventSource(stateID: .hidSystemState)
        for down in [true, false] {
            if let event = CGEvent(keyboardEventSource: source, virtualKey: 49, keyDown: down) { event.flags = .maskAlternate; event.post(tap: .cghidEventTap) }
        }
    }
    #endif
    func selectSettings(_ selection: String) {
        if selection == "Library" && settingsSelection != "Library" { previousSettingsSelection = settingsSelection }
        if selection != "Library" { recordings.playback.stop(); selectedHistory = nil; historySearchVisible = false; historySearch = "" }
        settingsSelection = selection
    }
    func leaveLibrary() { historySearchVisible = false; historySearch = ""; selectSettings(previousSettingsSelection) }
    func selectModel(_ id: String) { modelSession.select(id) }
    func reloadSelectedModel() { modelSession.selectionChanged() }
    func ensureHotkey() -> Bool { hotkey.ready || installHotkey() }
    @discardableResult func installHotkey() -> Bool {
        guard !quitting && !isTestAudio && !CommandLine.arguments.contains("--ui-fixture") && !ShortcutButton.isRecording && !MouseShortcutButton.isRecording else { return false }
        hotkey.onShortcut = { [weak self] down in self?.handleShortcut(down) }
        hotkey.onPush = { [weak self] down in self?.router.handle(down ? .pushDown : .pushUp) }
        hotkey.onMouse = { [weak self] down in self?.router.handle(down ? .mouseDown : .mouseUp) }
        hotkey.onEscape = { [weak self] in self?.router.handle(.cancel) }
        let installed = hotkey.install()
        if hotkey.registrationFailed { message = "A shortcut is unavailable. Choose another in Configuration → Keyboard Shortcuts." }
        else if message.contains("shortcut") || message.contains("Accessibility") { message = "" }
        return installed
    }
    func requestPermissions() {
        _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
        installHotkey()
    }
    func handleShortcut(_ down: Bool) {
        if down { if state == "recording" { LaunchTrace.mark("hotkey-stop") }; toggleRecording() }
    }
    func toggleRecording() { router.handle(.toggle) }
    func start(trigger: RecordingTrigger) { start(pushToTalk: trigger == .pushToTalk) }
    func start(pushToTalk: Bool = false) {
        guard !quitting, state == "idle" || state == "done", historyMigration == nil else { return }
        guard recordings.canAcceptRecording else {
            if recordings.needsRetry {
                recordings.retry()
                fail("Some recordings are unsaved. Retrying now. Check Library and available storage.")
            } else {
                fail("History is still saving. Try recording again in a moment.")
            }
            return
        }
        copiedToClipboard = false
        recordingUsesPushToTalk = pushToTalk
        guard let current = session.begin() else { return }
        recordings.playback.stop()
        Diagnostics.shared.record(.start)
        LaunchTrace.mark("recording-start-request")
        armPanelDeadline(seconds: 30, generation: current, message: "Recording could not start in time. Try again.")
        showPanel()
        modelSession.selectionChanged()
        sessionAutoPaste = UserDefaults.standard.object(forKey: "autoPaste") as? Bool ?? true
        if isTestAudio {
            if ProcessInfo.processInfo.environment["LIGHTTTS_TEST_PASTE"] == "1" {
                Task { [weak self] in self?.startFixture(current) }
            } else {
                startFixture(current)
            }
            return
        }
        #if DEBUG
        if let path = ProcessInfo.processInfo.environment["LIGHTTTS_TEST_WAV"] {
            do {
                testAudio = try AudioFileReader.read(URL(fileURLWithPath: path))
                recordingOpened(current)
            } catch { fail(error.localizedDescription) }
            return
        }
        #endif
        input.start(deviceUID: InputSelection.current, permission: {
            await AVCaptureDevice.requestAccess(for: .audio)
        }) { [weak self] event in
            guard let self, self.generation == current else { return }
            self.handleInput(event, current: current)
        }
    }

    private func startFixture(_ current: Int) {
        guard current == generation, state == "starting" else { return }
        do {
            try input.startFile(deviceUID: InputSelection.current) { [weak self] in self?.popup.setLevel($0) }
            recordingOpened(current)
        } catch { fail(error.localizedDescription) }
    }

    private func recordingOpened(_ current: Int) {
        started = Date()
        panelDeadline?.cancel()
        if session.advance(.recording, for: current) { showPanel() }
    }

    private func handleInput(_ event: InputSession.Event, current: Int) {
        switch event {
        case .opened:
            LaunchTrace.mark("capture-started")
            recordingOpened(current)
            audioDucking.begin(session: SessionID(generation: UInt64(current)), options: duckingOptions()) { [weak self] warning in
                guard let self, self.generation == current, self.state == "recording" else { return }
                self.message = warning ?? ""
            }
            AudioSettings.cue(start: true)
        case .signal(let signal):
            guard let route = input.route else { return }
            popup.setSignal(signal)
            switch signal {
            case .waiting: inputStatus = route.name + " · Waiting for samples"
            case .silent: inputStatus = route.name + " · Silent samples"
            case .receiving: inputStatus = route.name + " · Receiving audio"
            }
        case .level(let level):
            popup.setLevel(level)
        case .failure(.denied):
            fail("Microphone access is required. Enable it in System Settings.")
        case .failure(.unavailable):
            fail("Could not verify the selected microphone. Check the input and try again.")
        case .failure(let fault):
            let reason = fault == .stalled ? "Microphone stopped delivering samples." : "Microphone disconnected or changed."
            guard let name = input.route?.name, state == "recording" else { fail(reason); return }
            interrupted(input.stop(), from: name, reason: reason)
        }
    }

    // Never deliver partial text. Keep only verified, nonempty audio from an
    // interrupted recording under the same retention policy as other Library entries.
    private func interrupted(_ take: CapturedAudio?, from name: String, reason: String) {
        guard let samples = take?.pcm.samples, samples.contains(where: { $0.isFinite && $0 != 0 }) else {
            fail(reason + " Check the input and retry.")
            return
        }
        var item = HistoryEntry(text: "", date: started)
        item.inputName = name
        item.recordingDuration = Double(samples.count) / 16000
        item.mode = "Interrupted recording"
        recordings.commit(item, samples: samples)
        fail(reason + " Check Library to recover the recording.")
    }

    private func duckingOptions() -> DuckingOptions {
        let defaults = UserDefaults.standard
        let mode: DuckingOptions.Mode
        switch defaults.string(forKey: "recordingSound") ?? "Pause" {
        case "Pause": mode = .pause
        case "Mute": mode = .mute
        case "Lower": mode = .lower
        default: mode = .none
        }
        return DuckingOptions(
            mode: mode,
            increaseMicrophoneVolume: defaults.bool(forKey: "increaseMicVolume"), inputDevice: input.route?.device
        )
    }

    private func endDucking() {
        audioDucking.end(session: SessionID(generation: UInt64(generation)))
    }

    func stop() {
        guard state == "recording" else { return }
        Diagnostics.shared.record(.stop)
        LaunchTrace.mark("stop-enter")

        let stopFocus = sessionAutoPaste ? insertionService.captureAtStop() : NativeFocusCapture.copyTicket()
        LaunchTrace.mark("recording-stopped")
        let inputName = input.route?.name ?? "Audio file"
        let finishedCapture = input.stop()
        let rawSamples = testAudio ?? finishedCapture?.pcm.samples ?? []
        LaunchTrace.mark("capture-stopped")
        let elapsed = Date().timeIntervalSince(started)
        let recordingDate = started, recordDuration = Double(rawSamples.count) / 16000
        if inputStatus != nil { inputStatus = nil }
        if finishedCapture?.interrupted == true {
            interrupted(finishedCapture, from: inputName, reason: "The audio stream was interrupted.")
            return
        }
        let processingStart = Date()
        // The capture queue already owns hardware teardown. Only the sealed samples
        // are available to this transcription.
        LaunchTrace.mark("stop-setup-start")
        testAudio = nil
        endDucking()
        AudioSettings.cue(start: false)
        let current = generation
        guard session.advance(.processing, for: current) else { return }
        if isTestAudio { UserDefaults.standard.set("processing", forKey: "testRecordingState") }
        LaunchTrace.mark("stop-setup-end")
        armPanelDeadline(seconds: 330, generation: current, message: "Transcription timed out. Try recording again.")
        let usedPushToTalk = recordingUsesPushToTalk
        recordingUsesPushToTalk = false
        // An accidental tap or empty take just closes; only real input faults are reported.
        if elapsed < 0.5 { dismissSilently(); return }
        if let error = AudioProcessing.recordingError(samples: rawSamples, duration: elapsed, pushToTalk: usedPushToTalk) { fail(error); return }

        LaunchTrace.mark("model-check-start")
        let request = modelSession.claimAtStop()
        LaunchTrace.mark("model-check-end")
        LaunchTrace.mark("processing-task-enqueued")
        processing = Task { [finishedCapture] in
            defer { withExtendedLifetime(finishedCapture) {} }
            guard !Task.isCancelled, current == generation else { return }
            LaunchTrace.mark("processing-task-start")
            do {
                guard let request else { throw SpeechError.model("Download a model in Models settings first.") }
                let model = request.model
                let configuration = request.configuration
                if modelSession.engine.snapshot.loaded != configuration {
                    session.advance(.loading, for: current)
                    try await modelSession.engine.prepare(configuration)
                    try Task.checkCancellation(); guard current == generation else { return }
                    session.advance(.processing, for: current)
                }
                try Task.checkCancellation(); guard current == generation else { return }

                let remove = UserDefaults.standard.bool(forKey: "removeSilence"), normalize = UserDefaults.standard.bool(forKey: "normalizeAudio")
                LaunchTrace.mark("audio-processing-start")
                let samples: [Float]
                if remove || normalize {
                    samples = await Task.detached(priority: .userInitiated) { AudioProcessing.apply(rawSamples, removeSilence: remove, normalize: normalize) }.value
                } else { samples = rawSamples }
                try Task.checkCancellation()
                guard current == generation else { return }
                LaunchTrace.mark("audio-processing-end")
                guard !samples.isEmpty else { if current == generation { dismissSilently() }; return }
                LaunchTrace.mark("inference-start")
                let text = try await modelSession.engine.transcribe(PCM16k(samples: samples), using: configuration, purpose: .live)
                LaunchTrace.mark("inference-finished")

                guard current == generation else { return }
                guard !text.isEmpty else { dismissSilently(); return }
                if ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] != nil && ProcessInfo.processInfo.environment["LIGHTTTS_TEST_PASTE"] != "1" {
                    print("LIGHTTTS_TEST transcription completed, samples: \(samples.count)")
                    session.advance(.done, for: generation)
                    try? await Task.sleep(nanoseconds: 150_000_000); if current == generation { hide() }
                    return
                }
                guard session.claimDelivery(for: current) else { return }
                var item = HistoryEntry(text: text, date: recordingDate)
                item.inputName = inputName; item.recordingDuration = recordDuration; item.modelName = model.name; item.processingDuration = Date().timeIntervalSince(processingStart); item.mode = "Voice to text"
                stopFocus.receipt.onSubmit = { [weak self] in
                    guard let self, self.generation == current else { return }
                    self.recordings.commit(item, samples: self.isTestAudio ? nil : rawSamples)
                }
                LaunchTrace.mark("paste-start")
                let outcome = await insertionService.deliver(text, to: stopFocus, autoPaste: sessionAutoPaste) {
                    current == self.generation && self.processing?.isCancelled != true
                }
                LaunchTrace.mark("paste-end")
                try Task.checkCancellation(); guard current == generation, outcome.delivery != .skipped else { return }
                let pasteWarning = outcome.warning
                let copied = outcome.delivery == .copied

                LaunchTrace.mark(outcome.delivery == .copied ? "clipboard-verified" : "delivery-finished")
                if !stopFocus.receipt.submitted { stopFocus.receipt.submit() }
                finishDelivery(warning: pasteWarning, copied: copied)


            } catch { if current == generation { fail(error.localizedDescription) } }
        }
    }

    // Delivery is the ownership boundary: cancellation after this point cannot
    // discard the transcript or its recording, even if another session starts.
    func commitDelivered(_ entry: HistoryEntry, samples: [Float]?, warning: String?, copied: Bool) {
        recordings.commit(entry, samples: samples)
        finishDelivery(warning: warning, copied: copied)
    }

    private func finishDelivery(warning: String?, copied: Bool) {
        panelDeadline?.cancel()
        processing = nil
        popup.hide()
        copiedToClipboard = copied
        if let warning { fail(warning) }
        else if UserDefaults.standard.bool(forKey: "closeAfterTranscription") { hide() }
        else {
            session.advance(.done, for: generation)
            showPanel()
            let current = generation
            panelDeadline = Task { [weak self] in
                try? await Task.sleep(nanoseconds: copied ? 1_000_000_000 : 150_000_000)
                guard !Task.isCancelled, let self, self.generation == current, self.state == "done" else { return }
                self.hide()
            }
        }
        recordings.resumeIfReady()
        if isTestAudio { UserDefaults.standard.set("done", forKey: "testRecordingState") }
    }

    func cancel() {
        Diagnostics.shared.record(.cancel)
        finishSession(abortInference: processing != nil)
    }

    private func dismissSilently() {
        finishSession(abortInference: false)
    }

    private func finishSession(abortInference: Bool, failure: String? = nil) {
        panelDeadline?.cancel()
        endDucking()
        if abortInference { unloadEngine() }
        session.invalidate(failed: failure != nil)
        processing?.cancel()
        processing = nil
        input.cancel()
        if inputStatus != nil { inputStatus = nil }
        testAudio = nil
        recordingUsesPushToTalk = false
        message = failure ?? ""
        if failure != nil { showPanel() } else { hide() }
        recordings.resumeIfReady()
    }

    private func hide() {
        if session.stage != .idle { session.invalidate() }
        processing = nil
        if !quitting { modelSession.warmOnAC() }
        popup.hide(animated: true)
    }
    func refreshRecordingWindow() { showPanel() }
    func resetRecordingWindowPosition() { popup.resetPosition() }
    func showPreviewState(_ previewState: String) {
        session = .preview(.init(rawValue: previewState) ?? .idle, generation: generation)
        message = "Microphone access is required."
        showPanel()
    }
    private func unloadEngine() { modelSession.engine.invalidate(modelID: nil) }
    func fail(_ text: String) {
        Diagnostics.shared.record(.failure)
        finishSession(abortInference: processing != nil, failure: text)
        let current = generation
        panelDeadline = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            guard !Task.isCancelled, let self, self.generation == current, self.state == "error" else { return }
            self.cancel()
        }
    }
    private func armPanelDeadline(seconds: UInt64, generation: Int, message: String) {
        panelDeadline?.cancel()
        panelDeadline = Task { [weak self] in
            try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
            guard !Task.isCancelled, let self, self.generation == generation else { return }
            Diagnostics.shared.record(.timeout)
            self.fail(message)
        }
    }
    private func refreshHUD() {
        popup.refresh(state: state, message: message, copiedToClipboard: copiedToClipboard)
    }

    private func showPanel() {
        popup.show(state: state, message: message, copiedToClipboard: copiedToClipboard)
        if let signal = input.signal { popup.setSignal(signal) }
    }
    func refreshLoginStatus() { loginEnabled = SMAppService.mainApp.status == .enabled }
    func setLoginEnabled(_ enabled: Bool) {
        do { if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
        catch { message = error.localizedDescription }
        refreshLoginStatus()
    }
    func beginQuit() {
        guard !quitting else { return }
        quitting = true
        hotkey.stop()
        if let defaultsObserver { NotificationCenter.default.removeObserver(defaultsObserver) }
        recordings.close()
        modelSession.shutdown()
        library.cancelDownload(); processing?.cancel()
        endDucking()
        if state != "idle" { cancel() }
    }
    func finishQuit() async {
        await audioDucking.waitForRestoration()
        await ClipboardSession.shared.finish()
        await recordings.flush()
        await library.finishDownload()
        await modelSession.finishShutdown()
    }

}
