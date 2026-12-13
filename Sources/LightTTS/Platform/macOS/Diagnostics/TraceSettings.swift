import Foundation
import LightTTSCore
import LightTTSRuntime

/// An allowlist, never a defaults dictionary. Codes, modifiers, contents,
/// custom names, credentials, screen coordinates and paths are all excluded.
struct TraceSettings {
    let recording: UInt16
    let playback: UInt16
    let delivery: UInt16
    let shortcuts: UInt16
    let library: Int
    let model: Diagnostics.Alias
    let isDefault: Bool
    let pinned: Diagnostics.Alias?
    let keepLoaded: Bool
    let modelIdle: Int

    init(_ store: UserDefaults) {
        func enabled(_ key: String, _ fallback: Bool = false) -> Bool {
            store.object(forKey: key) as? Bool ?? fallback
        }
        func flags(_ bits: Bool...) -> UInt16 {
            bits.enumerated().reduce(0) { $1.element ? $0 | (1 << $1.offset) : $0 }
        }
        let popup = store.string(forKey: "recordingWindow") ?? "Mini"
        recording = flags(
            enabled("removeSilence"), enabled("normalizeAudio"),
            enabled("closeAfterTranscription"), enabled("recordOnMenubarClick"),
            popup == "Mini", popup == "None", popup == "Island")
        let mode = store.string(forKey: "recordingSound") ?? "Pause"
        playback = flags(
            mode == "Pause", mode == "Lower", mode == "Mute",
            enabled("increaseMicVolume"), store.string(forKey: "soundEffects") == "Off")
        delivery = flags(
            enabled("autoPaste", true), enabled("restoreClipboard", true),
            enabled("clipboardHistory", true), enabled("sendOnShift"))
        shortcuts = flags(
            enabled("pushShortcutEnabled"), enabled("rightOption"),
            (store.object(forKey: "mouseShortcut") as? Int ?? -1) >= 0)
        library = store.integer(forKey: "historyRetentionDays")
        let selected = store.string(forKey: "selectedModel") ?? ModelDefaults.selectedModel
        model = Diagnostics.Alias(selected)
        isDefault = selected == ModelDefaults.selectedModel
        let uid = store.string(forKey: "inputDeviceUID") ?? ""
        pinned = uid.isEmpty ? nil : Diagnostics.Alias(uid)
        keepLoaded = enabled("keepModelLoaded", true)
        modelIdle = store.object(forKey: "modelIdleTimeoutSeconds") as? Int ?? 300
    }

    func report(after old: TraceSettings?, log: Diagnostics = .shared) {
        if old?.recording != recording { log.trace(.recordingOptions, value: .flags(recording)) }
        if old?.playback != playback { log.trace(.playbackOptions, value: .flags(playback)) }
        if old?.delivery != delivery { log.trace(.deliveryOptions, value: .flags(delivery)) }
        if old?.shortcuts != shortcuts { log.trace(.shortcutOptions, value: .flags(shortcuts)) }
        if old?.library != library { log.trace(.libraryOptions, value: .count(library)) }
        if old?.model != model {
            log.identify(.modelChoice, model)
            log.trace(.configuration, value: .flags(isDefault ? 1 : 0))
        }
        if old == nil || old?.pinned != pinned {
            if let pinned {
                log.identify(.inputChoice, pinned)
            } else {
                log.trace(.inputChoice, value: .count(0))
            }
        }
        if old?.keepLoaded != keepLoaded {
            log.trace(.modelPolicy, value: .flags(keepLoaded ? 1 : 0))
        }
        if old?.modelIdle != modelIdle { log.trace(.modelIdleDeadline, value: .count(modelIdle)) }
    }
}
