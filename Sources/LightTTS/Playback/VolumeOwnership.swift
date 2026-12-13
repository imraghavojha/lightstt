import Foundation

protocol OutputVolumeControlling {
    func read(_ channel: UInt32) -> Float?
    func volumes() -> [(UInt32, Float)]
    func setVolume(_ value: Float, channel: UInt32) -> Bool
}

extension OutputVolumeControlling {
    func read(_ channel: UInt32) -> Float? {
        volumes().first { $0.0 == channel }?.1
    }
}

/// A writable master covers the entire device. Otherwise verify every
/// hardware channel in the requested scope, not just the first stereo pair.
enum VolumeLayout {
    static let maximumChannels: UInt32 = 256

    static func snapshot(
        read: (UInt32) -> Float?, channelCount: () -> UInt32?
    ) -> [(UInt32, Float)] {
        if let master = read(0) { return [(0, master)] }
        guard let count = channelCount(), (1...maximumChannels).contains(count) else { return [] }
        var levels: [(UInt32, Float)] = []
        levels.reserveCapacity(Int(count))
        for channel in 1...count {
            guard let value = read(channel) else { return [] }
            levels.append((channel, value))
        }
        return levels
    }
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
        changed.removeAll()
        // Writes are synchronous with respect to this queue only. A linked
        // device or the user can change the next channel during the first
        // IPC. Notifications may still be queued when we get here.
        for (channel, original) in originals where target(original) != original {
            guard controller.read(channel) == original,
                controller.setVolume(target(original), channel: channel)
            else {
                changed.insert(channel)
                continue
            }
        }
        var verifiedLayout = false
        for attempt in 0..<3 {
            if attempt > 0 {
                guard let waitForUpdate else { break }
                waitForUpdate()
            }
            // A partial snapshot is never proof of mute. Still track individual
            // writes that can be verified, so a lost channel cannot strand the rest.
            let readback = read()
            verifiedLayout = readback?.keys == originals.keys
            var stillPending = !verifiedLayout
            for (channel, original) in originals {
                if changed.contains(channel) { continue }
                guard let value = readback?[channel] ?? controller.read(channel) else {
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
        complete = verifiedLayout && previous.count == originals.count && changed.isEmpty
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
        var owned = [UInt32: Adjustment]()
        var failed = false
        for (channel, entry) in previous {
            guard let current = controller.read(channel) else {
                failed = true
                continue
            }
            guard !changed.contains(channel) && current == entry.applied else { continue }
            if entry.original != entry.applied
                && !controller.setVolume(entry.original, channel: channel)
            {
                failed = true
            }
            owned[channel] = entry
        }
        guard !failed else { return .unconfirmed }
        for attempt in 0..<3 {
            if attempt != 0 {
                guard let waitForUpdate else { break }
                waitForUpdate()
            }
            if owned.allSatisfy({ controller.read($0.key) == $0.value.original }) {
                return owned.count == previous.count && changed.isEmpty ? .restored : .userAdjusted
            }
        }
        return .unconfirmed
    }
}
