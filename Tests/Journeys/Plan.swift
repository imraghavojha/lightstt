import Foundation

enum Fault: Int, CaseIterable {
    case denied, cancelOpening, permissionTimeout, wrongRoute, cancelRecording
    case disconnected, stalled, silent, noDrain, cancelDrain, cancelLoading
    case brokenHelper, lateHelper, cancelInference, cancelFocus, newerClipboard
    case writeFailed, success
}

enum PlayerAction: Int, CaseIterable {
    case playing, alreadyPaused, denied, interrupted, manualRestart, changedItem, exited
    case ignoresPause, ignoresResume, latePause
}

struct Take: Hashable {
    var fault: Fault
    let trigger: RecordingTrigger
    let pin: Bool
    let firstDevice: Bool
    let settling: Int
    let player: PlayerAction
    let volumeAction: Int
    let lengthTicks: Int
    let model: Int
    let switchTo: Int
    let pluggedIn: Bool
    let keepLoaded: Bool
    let overlap: Bool
    let method: Int

    var id: UInt32 { firstDevice ? 7 : 12 }
    var uid: String { "input-\(id)" }
    var selection: String { pin ? uid : "" }
    var duration: Double { Double(lengthTicks) / 1_000 }
    var policy: ModelResidencyPolicy {
        ModelResidencyPolicy(keepLoaded: keepLoaded, onACPower: pluggedIn, unloadAfter: 3)
    }
    var configuration: EngineConfiguration { Self.config(model) }
    var next: EngineConfiguration { Self.config(switchTo) }
    private static func config(_ i: Int) -> EngineConfiguration {
        EngineConfiguration(modelID: "model-\(i / 2)", language: i % 2 == 0 ? "en" : "auto")
    }
    var phrase: String {
        "\(configuration.modelID) \(configuration.language) 👩🏻‍🔬\r\ne\u{301} \(lengthTicks)"
    }
    var audio: [Float] {
        switch fault {
        case .stalled: return []
        case .silent: return [0, 0, 0]
        default: return [0.25, Float(id) / 32, -0.875, Float(lengthTicks) / 2048]
        }
    }
    var start: ShortcutEvent {
        switch trigger {
        case .toggle: return .toggle
        case .pushToTalk: return .pushDown
        case .mouse: return .mouseDown
        }
    }
    var end: ShortcutEvent {
        switch trigger {
        case .toggle: return .toggle
        case .pushToTalk: return .pushUp
        case .mouse: return .mouseUp
        }
    }
}

/// Fixed generator across Swift releases. The final take always goes
/// through normal stop, recognition, exact text and clipboard readback.
struct Plan {
    private var value: UInt64
    init(seed: Int) { value = UInt64(seed) }
    private mutating func choose(_ n: Int) -> Int {
        value = value &* 6364136223846793005 &+ 1442695040888963407
        return Int(value >> 32) % n
    }
    private mutating func bit() -> Bool { choose(2) == 1 }
    private mutating func take(_ fault: Fault) -> Take {
        Take(
            fault: fault, trigger: [.toggle, .pushToTalk, .mouse][choose(3)], pin: bit(),
            firstDevice: bit(), settling: choose(3),
            player: PlayerAction.allCases[choose(PlayerAction.allCases.count)],
            volumeAction: choose(4), lengthTicks: 600 + choose(700), model: choose(6),
            switchTo: choose(6), pluggedIn: bit(), keepLoaded: bit(), overlap: bit(),
            method: choose(3))
    }
    mutating func draws() -> [Take] {
        var result = [Take]()
        let count = 2 + choose(3)
        for _ in 0..<count {
            let fault = Fault.allCases[choose(Fault.allCases.count - 1)]
            result.append(take(fault))
        }
        result.append(take(.success))
        return result
    }
}

@MainActor
enum Check {
    static var seed = 0
    static var step = 0
    static func require(_ valid: Bool, _ issue: String, line: Int = #line) {
        if !valid {
            fputs("FAIL journey seed \(seed) take \(step) line \(line) \(issue)\n", stderr)
            exit(1)
        }
    }
    static func until(_ issue: String, line: Int = #line, _ condition: () -> Bool) async {
        let end = DispatchTime.now().uptimeNanoseconds + 5_000_000_000
        while !condition() {
            require(DispatchTime.now().uptimeNanoseconds < end, issue, line: line)
            await Task.yield()
        }
    }
}
