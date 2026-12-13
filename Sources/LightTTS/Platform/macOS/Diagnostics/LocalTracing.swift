import AVFoundation
import AppKit
import ApplicationServices
import Foundation
import LightTTSCore
import LightTTSRuntime

/// Only the Diagnostics bundle opts into persistent logging. A saved stop
/// survives relaunches. The Standard binary can still export or erase a
/// previous journal without starting a new one.
@MainActor final class LocalTracing: ObservableObject {
    static let shared = LocalTracing(
        root: directory, defaults: .standard, canRecord: diagnosticBuild, logger: .shared)
    static let diagnosticBuild =
        Bundle.main.object(forInfoDictionaryKey: "LightTTSDiagnostics") as? Bool == true
    static let stopped = "localTraceStopped"
    static var directory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("LightTTS-Local-Traces", isDirectory: true)
    }
    private let root: URL
    private let defaults: UserDefaults
    private let canRecord: Bool
    private let logger: Diagnostics
    private let resources = TraceResources()

    init(root: URL, defaults: UserDefaults, canRecord: Bool, logger: Diagnostics) {
        self.root = root
        self.defaults = defaults
        self.canRecord = canRecord
        self.logger = logger
    }

    private lazy var journal = TraceJournal(archive: TraceArchive(root: root)) {
        [resources] in resources.snapshot()
    }
    private var listeners: [(NotificationCenter, NSObjectProtocol)] = []
    private var snapshot: TraceSettings?
    private var previousMic: AVAuthorizationStatus?
    private var previousAX: Bool?
    @Published private(set) var enabled = false
    @Published private(set) var busy = false
    @Published private(set) var status = ""

    static func launch() {
        guard diagnosticBuild else { return }
        let owner = shared
        HelperProcess.observe { [resources = owner.resources] in resources.observe($0, event: $1) }
        owner.start(launching: true)
    }

    func start(launching: Bool = false) {
        guard canRecord, !enabled, !busy else { return }
        if launching && defaults.bool(forKey: Self.stopped) { return }
        enabled = true
        if !launching { defaults.set(false, forKey: Self.stopped) }
        journal.start()
        logger.attach(journal)
        logger.trace(
            launching ? .launch : .traceEnabled, attempt: Diagnostics.outsideTake)
        settings()
        if !launching {
            logger.trace(ModelSession.readPower() ? .onAC : .onBattery)
        }
        permissions()
        listen(.default, UserDefaults.didChangeNotification) { $0.settings() }
        listen(.default, NSApplication.didBecomeActiveNotification) { $0.permissions() }
        let workspace = NSWorkspace.shared.notificationCenter
        listen(workspace, NSWorkspace.willSleepNotification) { $0.logger.trace(.sleep) }
        listen(workspace, NSWorkspace.didWakeNotification) {
            $0.logger.trace(.wake)
            $0.permissions()
        }
        refresh()
    }

    private func listen(
        _ center: NotificationCenter, _ name: Notification.Name,
        _ handler: @escaping @MainActor (LocalTracing) -> Void
    ) {
        let observer = center.addObserver(forName: name, object: nil, queue: .main) {
            [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.enabled else { return }
                handler(self)
            }
        }
        listeners.append((center, observer))
    }

    private func settings() {
        let next = TraceSettings(defaults)
        next.report(after: snapshot, log: logger)
        snapshot = next
    }

    func permissions() {
        guard enabled else { return }
        let mic = AVCaptureDevice.authorizationStatus(for: .audio)
        if previousMic != mic {
            previousMic = mic
            switch mic {
            case .notDetermined: logger.trace(.microphoneUndecided)
            case .authorized: logger.trace(.microphoneGranted)
            case .denied: logger.trace(.microphoneDenied)
            case .restricted: logger.trace(.microphoneRestricted)
            @unknown default: logger.trace(.permissionQuery)
            }
        }
        let trusted = AXIsProcessTrusted()
        if previousAX != trusted {
            previousAX = trusted
            logger.trace(trusted ? .accessibilityGranted : .accessibilityMissing)
        }
    }

    func stop(shutdown: Bool = false) {
        guard enabled else { return }
        enabled = false
        logger.detach(shutdown: shutdown)
        for (center, token) in listeners { center.removeObserver(token) }
        listeners.removeAll()
        snapshot = nil
        previousAX = nil
        previousMic = nil
        journal.stop(wait: shutdown)
        if !shutdown {
            defaults.set(true, forKey: Self.stopped)
            status = "Tracing stopped. Previous events are still available."
        }
    }

    func refresh() {
        guard enabled, !busy else { return }
        journal.inspect { result in
            Task { @MainActor [weak self] in
                guard let self, self.enabled && !self.busy else { return }
                self.status =
                    result.failed == 0 && result.dropped == 0
                    ? "Tracing locally. \(result.written) events written since launch."
                    : "Incomplete trace. \(result.failed) write failures and \(result.dropped) dropped events. Check disk space."
            }
        }
    }

    func export(to url: URL) {
        guard !busy else { return }
        busy = true
        status = "Preparing a private copy…"
        journal.export(to: url) { result in
            Task { @MainActor [weak self] in
                self?.busy = false
                switch result {
                case .success(let report):
                    self?.status =
                        report.records == 0 && report.invalid == 0
                        ? "No trace events to export."
                        : "Exported \(report.records) events. \(report.invalid) unreadable rows were excluded."
                case .failure:
                    self?.status =
                        "Could not export. Choose a new filename in a writable local folder."
                }
            }
        }
    }

    func erase() {
        guard !busy else { return }
        stop()
        busy = true
        journal.erase { erased in
            Task { @MainActor [weak self] in
                self?.busy = false
                self?.status =
                    erased
                    ? "Local traces erased. Exported copies were left alone."
                    : "Could not erase all local traces."
            }
        }
    }
}
