import Foundation

enum ReconnectedFolderTests {
    @MainActor static func run() async throws {
        let fm = FileManager.default
        var failures = 0
        for mode in 0...3 {
            // A new take takes precedence over stale data. An older Library
            // might include intentionally deleted items, so do not merge it
            // silently. Preserve it for explicit recovery instead.
            let base = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? fm.removeItem(at: base) }
            let local = base.appendingPathComponent("default")
            let removable = base.appendingPathComponent("external")
            let externalFile = removable.appendingPathComponent("history.json")
            let target = mode == 1 ? removable : local
            let targetFile = target.appendingPathComponent("history.json")
            let archive = HistoryArchive()
            let old = HistoryEntry(text: "obsolete", date: Date())
            let first = HistoryEntry(text: "current", date: Date())
            let last = HistoryEntry(text: "next", date: Date())
            let prior = try JSONEncoder().encode([old])
            archive.beginLoading(from: externalFile) { path in
                try JSONDecoder().decode([HistoryEntry].self, from: Data(contentsOf: path))
            }
            let initial = await archive.loaded()
            precondition(!initial.unreadable && initial.entries.isEmpty)
            archive.installed()
            try fm.createDirectory(at: target, withIntermediateDirectories: true)
            if mode == 3 {
                try fm.createDirectory(at: targetFile, withIntermediateDirectories: false)
            } else {
                try prior.write(to: targetFile)
            }
            var writes = 0
            archive.save([first], to: externalFile, fallback: local) { value in
                if (value.error != nil) == (mode == 3) && value.fellBack == (mode != 1)
                    && value.preservedPrevious == (mode != 3)
                {
                    writes += 1
                }
            }
            await archive.flush()
            if mode == 3 {
                let untouched = try fm.contentsOfDirectory(atPath: local.path)
                precondition(writes == 1 && untouched == ["history.json"])
                continue
            }
            if mode == 2 {
                // A second save still carries the requested URL. The main
                // actor has not yet switched its settings to the fallback.
                try fm.createDirectory(at: removable, withIntermediateDirectories: true)
                try prior.write(to: externalFile)
            }
            archive.save([last, first], to: externalFile, fallback: local) { value in
                if value.error == nil && !value.preservedPrevious && value.fellBack == (mode != 1) {
                    writes += 1
                }
            }
            await archive.flush()
            let files = try fm.contentsOfDirectory(at: target, includingPropertiesForKeys: nil)
            let copies = files.filter { $0.lastPathComponent != "history.json" }
            let preserved = copies.count == 1 && (try? Data(contentsOf: copies[0])) == prior
            let active = try JSONDecoder().decode(
                [HistoryEntry].self, from: Data(contentsOf: targetFile)
            ).map(\.id)
            let valid = active == [last.id, first.id]
            let returned = mode != 2 || (try? Data(contentsOf: externalFile)) == prior
            print(
                "LAB library.reconnect",
                [mode, writes, preserved ? 1 : 0, valid ? 1 : 0, returned ? 1 : 0])
            fflush(stdout)
            if !preserved || !valid || !returned || writes != 2 { failures += 1 }
        }
        precondition(failures == 0, "Unexpected Library overwritten or split between folders")
        print("PASS previous local Library protected, reappearing volume and queued saves")
    }
}
