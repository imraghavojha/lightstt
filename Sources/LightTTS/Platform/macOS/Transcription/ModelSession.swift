import Foundation
import IOKit.ps
import LightTTSCore
import LightTTSRuntime

/// Bridges installation, preferences and power events to the single live helper.
/// An explicit Stop freezes the whole request, including the fallback language.
@MainActor
final class ModelSession {
    struct Request {
        let model: Model
        let configuration: EngineConfiguration

        func needs(_ id: String) -> Bool {
            model.id == id || model.fallbackID == id
        }
    }

    private let library: ModelLibrary
    let engine: TranscriptionService
    private let lifetime = DispatchGroup()
    private let defaults = UserDefaults.standard
    private let testModel = ProcessInfo.processInfo.environment["LIGHTTTS_TEST_MODEL"]
    private var source: CFRunLoopSource?
    private var connected = ModelSession.readPower()
    private var phase: RecordingPhase = .idle
    private var policy: ModelResidencyPolicy?
    private var active: Request?
    var historyRequest: Request?
    private(set) var closed = false

    init(library: ModelLibrary, onFailure: @escaping @MainActor (String) -> Void) {
        self.library = library
        engine = makeNativeTranscriptionService(
            lifetime: lifetime,
            resolveModel: { [weak library] id in
                guard let model = library?.installed(id)
                else { throw SpeechError.model("Download a model in Models settings first.") }
                return model
            }, onFailure: onFailure)
        library.canDelete = { [weak self] id in
            guard let self else { return false }
            guard active?.needs(id) != true, historyRequest?.needs(id) != true else { return false }
            switch phase {
            case .starting, .recording:
                return selected()?.needs(id) != true
            default: return true
            }
        }
        library.onInvalidation = { [weak self] id in
            if let id { self?.engine.invalidate(modelID: id) }
            self?.selectionChanged()
        }
        source = IOPSNotificationCreateRunLoopSource(
            { context in
                guard let context else { return }
                let owner = Unmanaged<ModelSession>.fromOpaque(context).takeUnretainedValue()
                Task { @MainActor [weak owner] in owner?.powerChanged() }
            }, Unmanaged.passUnretained(self).toOpaque())?.takeRetainedValue()
        if let source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode) }
        update(phase: .idle)
    }

    deinit {
        if let source { CFRunLoopSourceInvalidate(source) }
    }

    private var selectedID: String {
        testModel ?? defaults.string(forKey: "selectedModel") ?? ModelDefaults.selectedModel
    }

    func selected() -> Request? {
        let id = selectedID
        guard let model = library.installed(id)
        else { return nil }
        let language = defaults.string(forKey: "canaryLanguage." + (model.fallbackID ?? id)) ?? "en"
        return Request(model: model, configuration: .init(modelID: id, language: language))
    }

    func claimAtStop() -> Request? {
        active = selected()
        if let active {
            Diagnostics.shared.identify(.modelClaimed, .init(active.model.id))
            Diagnostics.shared.trace(
                .claimedDefault,
                value: .flags(active.model.id == ModelDefaults.selectedModel ? 1 : 0))
        } else {
            Diagnostics.shared.trace(.modelMissing)
        }
        return active
    }

    func select(_ id: String) {
        guard !closed, selectedID != id,
            library.installed(id) != nil
        else { return }
        defaults.set(id, forKey: "selectedModel")
        if case .processing = phase {
            Diagnostics.shared.record(.modelDeferred)
        } else {
            Diagnostics.shared.record(.modelChanged)
        }
        selectionChanged()
    }

    func selectionChanged() {
        guard !closed else { return }
        Diagnostics.shared.identify(.modelSelected, .init(selectedID))
        engine.select(selected()?.configuration)
    }

    func warmOnAC() {
        guard !closed, policy?.onACPower == true else { return }
        selectionChanged()
    }

    private static func readPower() -> Bool {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
            let source = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue()
        else { return false }
        return source as String == kIOPSACPowerValue
    }

    private func powerChanged() {
        let next = Self.readPower()
        guard !closed, connected != next else { return }
        connected = next
        update(phase: phase)
        warmOnAC()
    }

    func update(phase next: RecordingPhase) {
        guard !closed else { return }
        if source == nil { connected = Self.readPower() }
        let nextPolicy = ModelResidencyPolicy(
            keepLoaded: defaults.object(forKey: "keepModelLoaded") as? Bool ?? true,
            onACPower: connected,
            unloadAfter: (defaults.object(forKey: "modelIdleTimeoutSeconds") as? NSNumber)?
                .doubleValue ?? 300)
        // An unrelated UserDefaults change must never extend a battery idle deadline.
        guard next != phase || nextPolicy != policy else { return }
        if policy?.onACPower != nextPolicy.onACPower {
            Diagnostics.shared.trace(nextPolicy.onACPower ? .onAC : .onBattery)
        }
        phase = next
        policy = nextPolicy
        switch next {
        case .processing: break
        default: active = nil
        }
        engine.updateResidency(policy: nextPolicy, phase: next)
    }

    /// Includes detached history, cancelled warm-ups and clients previously
    /// retired on a model switch. Ignore signal delivery and await waitpid.
    func finishShutdown() async {
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            lifetime.notify(queue: .main) { done.resume() }
        }
    }

    func shutdown() {
        guard !closed else { return }
        closed = true
        if let source { CFRunLoopSourceInvalidate(source) }
        engine.shutdown()
    }
}
