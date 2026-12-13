import LightTTSRuntime
import AppKit
import SwiftUI
import AVFoundation
import ApplicationServices
import LightTTSCore

import Darwin



@MainActor final class AppController: NSObject, ObservableObject, RecordingActions {
    private lazy var session = RecordingLifecycle(clock: NativeTranscriptionScheduler(), changed: { [weak self] phase in
        guard let self else { return }
        Diagnostics.shared.changed(phase)
        self.hotkey.setRecording(CancelRegistrationState.isActiveSession(self.state))
        self.modelSession.update(phase: phase)
        self.refreshHUD()
    }, expired: { [weak self] in self?.handleDeadline($0) })
    var state: String { session.stage.rawValue }
    var snapshot: RecordingSnapshot { session.snapshot }
    private var generation: Int { session.generation }
    private lazy var router = RecordingTriggerRouter(recording: self, scheduler: NativeTranscriptionScheduler(), diagnostics: .shared)
    @Published var settingsSelection = "Sound"
    private var previousSettingsSelection = "Sound"
    var message = "" {
        willSet { if message != newValue { objectWillChange.send() } }
        didSet { if oldValue != message { refreshHUD() } }
    }
    private(set) var copiedToClipboard = false { didSet { if oldValue != copiedToClipboard { refreshHUD() } } }
    @Published var historySearch = ""
    @Published var historySearchVisible = false
    @Published var selectedHistory: HistoryEntry?
    @Published var showAdvanced = false
    @Published var historySegmented = false
    private(set) lazy var login = LoginSetting { [weak self] in self?.message = $0 }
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

    let signalLabel = MicrophoneLabel()
    private(set) var inputStatus: String? {
        get { signalLabel.value }
        set { signalLabel.value = newValue }
    }
    private let input = InputSession(factory: NativeCaptureDriverFactory(), scheduler: NativeTranscriptionScheduler())
    private let audioDucking = AudioDuckingService(driver: NativeAudioDuckingDriver())
    private lazy var live = LiveCapture(lifecycle: session, input: input, media: audioDucking)
    private let insertionService = makeNativeInsertionService()
    private let isTestAudio = !(ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"] ?? "").isEmpty

    private let popup = PopupPresenter()
    var recordingPanelVisible: Bool { popup.visible }
    var recordingPanelTransparent: Bool { popup.transparent }
    var recordingPanelJoinsSpaces: Bool { popup.joinsSpaces }
    private let hotkey = HotkeyMonitor()
    private lazy var processor = TakeProcessor(
        lifecycle: session, engine: modelSession.engine, insertion: insertionService)
    private var testAudio: [Float]?
    private var defaultsObserver: NSObjectProtocol?
    private(set) lazy var recordings = HistoryLibrary(
        models: modelSession,
        recording: { [weak self] in self.map { $0.quitting || CancelRegistrationState.isActiveSession($0.state) } ?? true },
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
        hotkey.onContact = { [weak self] in self?.input.progressRequired = $0 }
        library.onChange = { [weak self] in self?.objectWillChange.send() }
        library.onMessage = { [weak self] in self?.message = $0 }
        modelSession.update(phase: .idle)
        recordings.beginLoading()
        Task {
            let catalog = await Task.detached(priority: .utility) { () -> [Model] in
                let catalog = (try? ModelCatalog.load()) ?? []
                let custom = UserDefaults.standard.data(forKey: "customModels").flatMap { try? JSONDecoder().decode([Model].self, from: $0) } ?? []
                return catalog + custom
            }.value

            guard !self.modelSession.closed else { return }
            self.library.installCatalog(catalog)
            await self.recordings.finishLoading()
            guard !self.modelSession.closed else { return }
            if CommandLine.arguments.contains("--history-detail") { self.selectedHistory = self.history.first }
            LaunchTrace.mark("catalog-ready"); self.onCatalogReady?()
            if !self.quitting && !CommandLine.arguments.contains("--ui-fixture") { self.modelSession.warmOnAC() }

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
    @objc private func shortcutsChanged() { Diagnostics.shared.trace(.shortcutsReconfigured); if !ShortcutButton.isRecording && !MouseShortcutButton.isRecording { installHotkey() } }
    @objc private func shortcutCaptureChanged() { if ShortcutButton.isRecording || MouseShortcutButton.isRecording { Diagnostics.shared.trace(.shortcutsSuspended); hotkey.stop() } else { installHotkey() } }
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
        if selection != "Library" {
            recordings.playback.stop()
            if selectedHistory != nil { selectedHistory = nil }
            if historySearchVisible { historySearchVisible = false }
            if !historySearch.isEmpty { historySearch = "" }
        }
        if selection != settingsSelection { settingsSelection = selection }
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
        Diagnostics.shared.trace(installed && !hotkey.registrationFailed ? .hotkeyInstalled : .hotkeyUnavailable)
        if hotkey.registrationFailed { message = "A shortcut is unavailable. Choose another in Configuration → Keyboard Shortcuts." }
        else if message.contains("shortcut") || message.contains("Accessibility") { message = "" }
        return installed
    }
    func requestPermissions() {
        Diagnostics.shared.trace(.permissionQuery)
        _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
        installHotkey()
    }
    func handleShortcut(_ down: Bool) {
        if down { if state == "recording" { LaunchTrace.mark("hotkey-stop") }; toggleRecording() }
    }
    func toggleRecording() { router.handle(.toggle) }
    @discardableResult func start(trigger: RecordingTrigger = .toggle) -> SessionID? {
        guard !quitting, state == "idle" || state == "done", historyMigration == nil else {
            Diagnostics.shared.trace(.startRejected)
            return nil
        }
        guard recordings.canAcceptRecording else {
            Diagnostics.shared.trace(.historyBacklog)
            if recordings.needsRetry {
                recordings.retry()
                fail("Some recordings are unsaved. Retrying now. Check Library and available storage.")
            } else {
                fail("History is still saving. Try recording again in a moment.")
            }
            return nil
        }
        copiedToClipboard = false
        let autoPaste = UserDefaults.standard.object(forKey: "autoPaste") as? Bool ?? true
        guard let current = session.begin(trigger: trigger, autoPaste: autoPaste) else { return nil }
        switch trigger {
        case .toggle: Diagnostics.shared.trace(.fromToggle)
        case .pushToTalk: Diagnostics.shared.trace(.fromPush)
        case .mouse: Diagnostics.shared.trace(.fromMouse)
        }
        openInput(current)
        return SessionID(generation: UInt64(current))
    }

    private func openInput(_ current: Int) {
        recordings.playback.stop()
        LaunchTrace.mark("recording-start-request")
        showPanel()
        modelSession.selectionChanged()
        guard generation == current, session.stage == .starting else { return }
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
                fixtureOpened(current)
            } catch { fail(error.localizedDescription) }
            return
        }
        #endif
        live.start(current, deviceUID: InputSelection.current, permission: {
            #if LIGHTTTS_LIVE
            AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
            #else
            await AVCaptureDevice.requestAccess(for: .audio)
            #endif
        }, options: Self.duckingOptions) { [weak self] in self?.handleInput($0) }
    }

    private func startFixture(_ current: Int) {
        guard current == generation, state == "starting" else { return }
        do {
            try input.startFile(deviceUID: InputSelection.current) { [weak self] in self?.handleLevel($0) }
            fixtureOpened(current)
        } catch { fail(error.localizedDescription) }
    }

    private func handleLevel(_ level: Float) {
        hotkey.recordingProgress()
        if state == "recording" { popup.setLevel(level) }
    }

    private func fixtureOpened(_ current: Int) {
        if session.opened(current) {
            Diagnostics.shared.record(.captureLive)
            showPanel()
        }
    }

    private func handleInput(_ event: LiveCapture.Event) {
        switch event {
        case .opened:
            Diagnostics.shared.record(.captureLive)
            showPanel()
        case .ready: AudioSettings.cue(start: true)
        case .warning(let warning): message = warning ?? ""
        case .signal(let route, let signal):
            popup.setSignal(signal)
            switch signal {
            case .waiting: inputStatus = route.name + " · Waiting for samples"
            case .silent: inputStatus = route.name + " · Silent samples"
            case .receiving: inputStatus = route.name + " · Receiving audio"
            }
        case .level(let level):
            handleLevel(level)
        case .failure(.denied):
            fail("Microphone access is required. Enable it in System Settings.")
        case .failure:
            fail("Could not verify the selected microphone. Check the input and try again.")
        case .interrupting(let fault):
            inputStatus = fault == .stalled ? "No microphone samples" : "Microphone disconnected or changed"
        case .interrupted(let fault, let name, let started, let take):
            let reason = fault == .stalled ? "Microphone stopped delivering samples." : "Microphone disconnected or changed."
            interrupted(take, from: name, started: started, reason: reason)
        }
    }

    // Never deliver partial text. Keep only verified, nonempty audio from an
    // interrupted recording under the same retention policy as other Library entries.
    private func interrupted(_ take: CapturedAudio?, from name: String, started: Date, reason: String) {
        Diagnostics.shared.trace(.captureInterrupted, value: .frames(take?.pcm.count ?? 0))
        Diagnostics.shared.record(.incomplete)
        guard let samples = take?.pcm, samples.containsSignal else {
            fail(reason + " Check the input and retry.")
            return
        }
        var item = HistoryEntry(text: "", date: started)
        item.inputName = name
        item.recordingDuration = Double(samples.count) / 16000
        item.mode = "Interrupted recording"
        item.inputGapMinimumMS = take?.timingGap.minimumMilliseconds
        recordings.commit(item, audio: samples)
        fail(reason + " Check Library to recover the recording.")
    }

    private static func duckingOptions(_ route: InputRoute) -> DuckingOptions {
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
            increaseMicrophoneVolume: defaults.bool(forKey: "increaseMicVolume"), input: route.identity
        )
    }

    func stop() {
        guard !quitting, let stop = live.seal() else { return }
        let context = stop.context
        let stopFocus = context.autoPaste ? insertionService.captureAtStop() : NativeFocusCapture.copyTicket()
        LaunchTrace.mark("recording-stopped")
        let processingStart = ProcessInfo.processInfo.systemUptime
        LaunchTrace.mark("stop-setup-start")
        let file = testAudio
        let finished = live.finish(stop, prepare: {
            testAudio = nil
            if isTestAudio { UserDefaults.standard.set("processing", forKey: "testRecordingState") }
            if inputStatus != nil { inputStatus = nil }
            LaunchTrace.mark("model-check-start")
            let request = modelSession.claimAtStop()
            LaunchTrace.mark("model-check-end")
            return request
        }) { [weak self] request, finishedCapture in
            guard let self else { return }
            LaunchTrace.mark("capture-stopped")
            Diagnostics.shared.trace(.captureSealed)
            if finishedCapture?.interrupted == true {
                self.interrupted(finishedCapture, from: stop.name, started: context.started, reason: "The audio stream was interrupted.")
                return
            }
            let rawSamples = file.map(PCM16k.init(samples:)) ?? finishedCapture?.pcm ?? PCM16k(samples: [])
            Diagnostics.shared.trace(.drainedFrames, value: .frames(rawSamples.count))
            if context.elapsed < 0.5 { self.dismissSilently(); return }
            if let error = AudioProcessing.recordingError(samples: rawSamples, duration: context.elapsed, pushToTalk: context.trigger == .pushToTalk) {
                self.fail(error)
                return
            }
            self.process(stop.id, context: context, request: request, focus: stopFocus, inputName: stop.name,
                processingStart: processingStart, rawSamples: rawSamples, timingGap: finishedCapture?.timingGap ?? .none)
        }
        if finished { AudioSettings.cue(start: false) }
        LaunchTrace.mark("stop-setup-end")
    }

    private func process(_ current: Int, context: RecordingLifecycle.Capture, request: ModelSession.Request?, focus stopFocus: FocusTicket,
        inputName: String, processingStart: TimeInterval, rawSamples: PCM16k, timingGap: InputClock.Interval) {
        let owner = stopFocus.receipt.attempt
        #if LIGHTTTS_EXERCISE
        let audioForHistory = rawSamples
        #else
        let audioForHistory = self.isTestAudio ? nil : rawSamples
        #endif
        let take = StoppedTake(
            request: request, focus: stopFocus, autoPaste: context.autoPaste, inputName: inputName,
            started: context.started, processingStart: processingStart, samples: rawSamples,
            archiveAudio: audioForHistory, timingGap: timingGap
        ) { [weak self] in self?.recordings.commit($0, audio: $1, owner: owner) }
        let fixture = isTestAudio && ProcessInfo.processInfo.environment["LIGHTTTS_TEST_PASTE"] != "1"
        processor.submit(take, for: current, fixtureOnly: fixture) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(.noSpeech): self.dismissSilently()
            case .success(.fixture(let count)):
                print("LIGHTTTS_TEST transcription completed, samples: \(count)")
                if self.session.delivered(current, copied: false) {
                    UserDefaults.standard.set("done", forKey: "testRecordingState")
                }
            case .success(.completed(let outcome)):
                LaunchTrace.mark(outcome.delivery == .copied ? "clipboard-verified" : "delivery-finished")
                self.finishDelivery(warning: outcome.warning, copied: outcome.delivery == .copied)
            case .failure(let error, let recovered):
                self.fail(error.localizedDescription, recovered: recovered)
            }
        }
    }

    // Delivery is the ownership boundary: cancellation after this point cannot
    // discard the transcript or its recording, even if another session starts.
    func commitDelivered(_ entry: HistoryEntry, samples: [Float]?, warning: String?, copied: Bool) {
        recordings.commit(entry, samples: samples)
        finishDelivery(warning: warning, copied: copied)
    }

    private func finishDelivery(warning: String?, copied: Bool) {
        if warning != nil || UserDefaults.standard.bool(forKey: "closeAfterTranscription") {
            popup.hide()
            copiedToClipboard = copied
            if let warning { fail(warning) } else { hide() }
        } else {
            popup.presentConfirmation {
                copiedToClipboard = copied
                if session.delivered(generation, copied: copied) { showPanel() }
            }
        }
        recordings.resumeIfReady()
        if isTestAudio { UserDefaults.standard.set("done", forKey: "testRecordingState") }
    }

    func cancel() {
        Diagnostics.shared.record(.cancel)
        finishSession()
    }

    private func dismissSilently() {
        Diagnostics.shared.record(.noSpeech)
        finishSession()
    }

    private func finishSession(failure: String? = nil) {
        live.cancel()
        processor.retire(recover: false)
        session.invalidate(failed: failure != nil)
        if inputStatus != nil { inputStatus = nil }
        testAudio = nil
        message = failure ?? ""
        if failure != nil { showPanel() } else { hide() }
        recordings.resumeIfReady()
    }

    private func hide() {
        if state != "idle" { Diagnostics.shared.record(.dismissed) }
        processor.retire(recover: false)
        if session.stage != .idle { session.invalidate() }
        if !quitting { modelSession.warmOnAC() }
        popup.hide(animated: true)
    }
    func refreshRecordingWindow() { showPanel() }
    func resetRecordingWindowPosition() { popup.resetPosition() }
    func showPreviewState(_ previewState: String) {
        session.preview(.init(rawValue: previewState) ?? .idle)
        message = "Microphone access is required."
        showPanel()
    }
    func fail(_ text: String, recovered: Bool = false) {
        Diagnostics.shared.record(.failure)
        let retained = processor.retire(recover: true) || recovered
        finishSession(failure: retained ? text + " Check Library to recover the recording." : text)
    }

    private func handleDeadline(_ deadline: RecordingLifecycle.Deadline) {
        let message: String
        switch deadline {
        case .error: cancel(); return
        case .copied, .confirmation: hide(); return
        case .opening: message = "Recording could not start in time. Try again."
        case .stalled: message = "Microphone stopped delivering samples."
        case .disconnected: message = "Microphone disconnected or changed."
        case .draining: message = "Microphone could not finish. Try recording again."
        case .transcribing: message = "Transcription timed out. Try recording again."
        case .delivering: message = "Text insertion timed out. Check the destination before pasting again."
        }
        Diagnostics.shared.record(.timeout)
        self.fail(message)
    }
    private func refreshHUD() {
        popup.refresh(state: state, message: message, copiedToClipboard: copiedToClipboard)
    }

    private func showPanel() {
        popup.show(state: state, message: message, copiedToClipboard: copiedToClipboard)
        if let signal = input.signal { popup.setSignal(signal) }
    }
    func beginQuit() {
        guard !quitting else { return }
        quitting = true
        Diagnostics.shared.record(.closing)
        hotkey.stop()
        recordings.stopPlaybackAndReprocessing()
        if state != "idle" { cancel() } else { live.cancel() }
    }

    func resolveQuit(onFailure: () -> HistoryLibrary.UnsavedDecision) async -> Bool {
        guard await recordings.mayQuit(onFailure: onFailure) else {
            quitting = false
            installHotkey()
            if !CommandLine.arguments.contains("--ui-fixture") { modelSession.warmOnAC() }
            return false
        }
        if let defaultsObserver { NotificationCenter.default.removeObserver(defaultsObserver) }
        recordings.close()
        modelSession.shutdown()
        library.cancelDownload()
        await finishQuit()
        return true
    }
    func finishQuit() async {
        await audioDucking.waitForRestoration()
        await ClipboardSession.shared.finish()
        await recordings.finishApprovedQuit()
        await library.finishDownload()
        await modelSession.finishShutdown()
    }

}

#if LIGHTTTS_EXERCISE
extension AppController {
    func exerciseRefresh() { modelSession.warmOnAC() }
    var exerciseWarming: String? { modelSession.engine.snapshot.warming?.modelID }
    var exerciseLoaded: String? { modelSession.engine.snapshot.loaded?.modelID }
}
#endif
