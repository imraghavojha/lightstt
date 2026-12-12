import Foundation

protocol OutputVolumeControlling {
    func volumes() -> [(UInt32, Float)]
    func setVolume(_ value: Float, channel: UInt32)
}

/// Owned by the audio session queue. Keep the exact, possibly quantized value read
/// back after the write. A later external change surrenders that channel permanently.
final class OutputVolumeSession {
    private struct Adjustment {
        let original: Float
        let applied: Float
    }

    enum Restoration { case unchanged, restored, userAdjusted, unconfirmed }

    private let controller: any OutputVolumeControlling
    private let waitForUpdate: (() -> Void)?
    private var previous: [UInt32: Adjustment] = [:]
    private var changed = Set<UInt32>()
    private var complete = false

    init(controller: any OutputVolumeControlling, waitForUpdate: (() -> Void)? = nil) {
        self.controller = controller
        self.waitForUpdate = waitForUpdate
    }

    private func read() -> [UInt32: Float]? {
        var snapshot: [UInt32: Float] = [:]
        for (channel, value) in controller.volumes() {
            guard value.isFinite, (0...1).contains(value), snapshot[channel] == nil else {
                return nil
            }
            snapshot[channel] = value
        }
        return snapshot.isEmpty ? nil : snapshot
    }

    @discardableResult
    func begin(factor: Float) -> Bool {
        guard (0...1).contains(factor) else { return false }
        return apply { $0 * factor }
    }

    @discardableResult
    func boost() -> Bool { apply { _ in 1 } }

    private func apply(target: (Float) -> Float) -> Bool {
        guard previous.isEmpty else { return complete }
        guard let originals = read() else { return false }
        for (channel, original) in originals where target(original) != original {
            controller.setVolume(target(original), channel: channel)
        }
        for attempt in 0..<3 {
            if attempt > 0 {
                guard let waitForUpdate else { break }
                waitForUpdate()
            }
            guard let readback = read() else { continue }
            var stillPending = false
            for (channel, original) in originals {
                guard let value = readback[channel] else {
                    stillPending = true
                    continue
                }
                let desired = target(original)
                if previous[channel] != nil {
                    observe(channel, value: value)
                } else if value == desired
                    || (desired > 0 && desired < original && value < original
                        && abs(value - desired) <= 0.05)
                {
                    previous[channel] = Adjustment(original: original, applied: value)
                } else if value == original {
                    stillPending = true
                } else {
                    changed.insert(channel)
                }
            }
            if !stillPending { break }
        }
        complete = previous.count == originals.count && changed.isEmpty
        return complete
    }

    func observe(_ channel: UInt32, value: Float?) {
        if let entry = previous[channel], value != entry.applied { changed.insert(channel) }
    }

    var channels: [UInt32] { Array(previous.keys) }

    @discardableResult
    func end() -> Restoration {
        defer {
            previous.removeAll()
            changed.removeAll()
            complete = false
        }
        guard !previous.isEmpty else { return .unchanged }
        guard let current = read() else { return .unconfirmed }
        let owned = previous.filter { channel, entry in
            !changed.contains(channel) && current[channel] == entry.applied
        }
        for (channel, entry) in owned where entry.original != entry.applied {
            controller.setVolume(entry.original, channel: channel)
        }
        guard previous.keys.allSatisfy({ current[$0] != nil }) else { return .unconfirmed }
        for attempt in 0..<3 {
            if attempt != 0 {
                guard let waitForUpdate else { break }
                waitForUpdate()
            }
            if let observed = read(), owned.allSatisfy({ observed[$0.key] == $0.value.original }) {
                return owned.count == previous.count ? .restored : .userAdjusted
            }
        }
        return .unconfirmed
    }
}
