import Foundation

/// Progress is published on the serial archive queue. Inject competing
/// filesystem events there, deterministically between preflight and copy.
private final class Interference: Progress, @unchecked Sendable {
    var afterPlan: (() -> Void)?
    var afterFirst: (() -> Void)?
    override var totalUnitCount: Int64 {
        didSet {
            guard totalUnitCount > 0 else { return }
            let first = afterPlan
            afterPlan = nil
            first?()
        }
    }
    override var completedUnitCount: Int64 {
        didSet {
            guard completedUnitCount > 0 else { return }
            let next = afterFirst
            afterFirst = nil
            next?()
        }
    }
}

enum FolderCopyTests {
    @MainActor static func run() async throws {
        let fm = FileManager.default
        let old = Data([1, 2, 3, 4])
        let marker = Data([9, 8, 7])
        var failed: [Int] = []
        for test in 0..<16 {
            let mode = test % 8
            let base = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? fm.removeItem(at: base) }
            let source = base.appendingPathComponent("original")
            let dest = base.appendingPathComponent("next", isDirectory: test >= 8)
            let recordings = source.appendingPathComponent("Recordings")
            let moved = dest.appendingPathComponent("Recordings")
            let borrowed = dest.appendingPathComponent("history.json")
            let race = moved.appendingPathComponent("other")
            let external = base.appendingPathComponent("unrelated")
            let file = "history.json"
            try fm.createDirectory(at: recordings, withIntermediateDirectories: true)
            try fm.createDirectory(at: dest, withIntermediateDirectories: true)
            try old.write(to: source.appendingPathComponent(file))
            try old.write(to: recordings.appendingPathComponent("first.wav"))
            try fm.createDirectory(
                at: recordings.appendingPathComponent("sub"), withIntermediateDirectories: false)
            try old.write(to: recordings.appendingPathComponent("sub/last.wav"))
            try marker.write(to: external)
            let progress = Interference(parent: nil, userInfo: nil)
            var fired = false
            switch mode {
            case 1:
                progress.afterPlan = {
                    try! marker.write(to: borrowed)
                    fired = true
                }
            case 2:
                progress.afterPlan = {
                    try! fm.createDirectory(at: moved, withIntermediateDirectories: false)
                    try! marker.write(to: race)
                    fired = true
                }
            case 3:
                progress.afterFirst = { [weak progress] in
                    try! marker.write(to: borrowed, options: .atomic)
                    fired = true
                    progress?.cancel()
                }
            case 4:
                progress.afterFirst = { [weak progress] in
                    fired = true
                    progress?.cancel()
                }
            case 5:
                try fm.createSymbolicLink(
                    at: borrowed, withDestinationURL: base.appendingPathComponent("absent"))
            case 6: progress.cancel()
            case 7: try marker.write(to: borrowed)
            default: break
            }
            let archive = HistoryArchive()
            var outcomes: [Bool] = []
            archive.copyFolder(from: source, to: dest, progress: progress) { result in
                switch result {
                case .success: outcomes.append(true)
                case .failure: outcomes.append(false)
                }
            }
            await archive.flush()
            let dir = try fm.contentsOfDirectory(atPath: dest.path)
            let complete = outcomes == [mode == 0] && (!(1...4).contains(mode) || fired)
            let intact: Bool
            switch mode {
            case 0:
                intact =
                    Set(dir) == [file, "Recordings"]
                    && progress.completedUnitCount == progress.totalUnitCount
                    && (try? Data(contentsOf: borrowed)) == old
                    && (try? Data(contentsOf: moved.appendingPathComponent("first.wav"))) == old
                    && (try? Data(contentsOf: moved.appendingPathComponent("sub/last.wav"))) == old
            case 1, 3, 7: intact = dir == [file] && (try? Data(contentsOf: borrowed)) == marker
            case 2: intact = dir == ["Recordings"] && (try? Data(contentsOf: race)) == marker
            case 5:
                intact =
                    dir == [file]
                    && (try? fm.destinationOfSymbolicLink(atPath: borrowed.path))
                        == base.appendingPathComponent("absent").path
            default: intact = dir.isEmpty
            }
            precondition(
                (try? Data(contentsOf: external)) == marker
                    && (try? Data(contentsOf: source.appendingPathComponent(file))) == old)
            print(
                "LAB migration.case",
                [
                    test, complete ? 1 : 0, intact ? 1 : 0, dir.count,
                    (try? Data(contentsOf: borrowed)) == marker ? 1 : 0,
                    (try? Data(contentsOf: race)) == marker ? 1 : 0,
                ])
            fflush(stdout)
            if !complete || !intact { failed.append(test) }
        }
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: root) }
        let nested = root.appendingPathComponent("Recordings/nested")
        let other = root.appendingPathComponent("separate")
        for dir in [nested, other] {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        for target in [nested, other] {
            if target == other {
                try fm.createSymbolicLink(
                    at: nested.appendingPathComponent("link"), withDestinationURL: other)
            }
            let test = HistoryFolderCopy(
                source: root, destination: target, progress: Progress(totalUnitCount: 0))
            do {
                try test.run()
                preconditionFailure("unsafe Library target accepted")
            } catch {}
            let contents = try fm.contentsOfDirectory(atPath: target.path)
            precondition(contents.isEmpty)
        }
        precondition(failed.isEmpty, "Competing folder changes were erased")
        print("PASS Library move, cancellation, late collisions and dangling links")
    }
}
