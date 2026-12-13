import Foundation
@main
struct Study {
    static func entry(_ n: Int, repeats: Int) -> HistoryEntry {
        var record = HistoryEntry(
            text: String(n) + "\n"
                + String(
                    repeating: "Words e\u{301} 🎵 \"test\" \\ // [], : { } . dictation проверка 资料",
                    count: abs(repeats)),
            date: Date(timeIntervalSinceReferenceDate: 800000000 + Double(n)))
        if repeats < 0 {
            var state = UInt64(n + 16123)
            var unique = [UInt8]()
            for _ in 0..<(abs(repeats) * 76) {
                state = state &* 6364136223846793005 &+ 1442695040888963407
                unique.append(UInt8(45 + (state >> 32) % 78))
            }
            record.text = String(decoding: unique, as: UTF8.self)
        }
        record.mode = "Voice to text"
        record.modelName = "Test"
        record.inputName = "Fixture"
        record.recordingDuration = 48.9
        record.processingDuration = 0.59
        record.waveform = (0..<48).map { i in Float((i * 31 + n * 7) % 71) / 71 }
        record.segments = (0..<7).map { i in
            RecordingSegment(start: Double(i) + 0.1, end: Double(i) + 0.8)
        }
        record.audioFile = record.id.uuidString + ".wav"
        return record
    }
    // Compare independently re-encoded bytes. Decomposed text and changes
    // to fields other than text must survive a save involving a cache hit.
    static func verify(_ data: Data, _ intended: [HistoryEntry]) throws {
        let loaded = try JSONDecoder().decode([HistoryEntry].self, from: data)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let actual = try encoder.encode(loaded)
        let expected = try encoder.encode(intended)
        precondition(actual == expected)
    }

    static func regressions() throws {
        let writer = HistoryIndex()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("history.json")
        var items = (0..<500).map { entry($0, repeats: $0 == 499 ? 1_024 : 4) }
        let fields = Mirror(reflecting: items[0]).children.compactMap(\.label)
        precondition(
            fields == [
                "id", "text", "date", "audioFile", "inputName", "modelName", "recordingDuration",
                "processingDuration", "mode", "inputGapMinimumMS", "segments", "waveform",
            ], "Add coverage for each new field")
        func roundTrip() throws {
            try writer.save(items, to: file)
            try verify(Data(contentsOf: file), items)
        }
        try roundTrip()
        for i in 0..<60 {
            let n = (i * 37) % items.count
            switch i % 12 {
            case 0:
                items[n].text = "é"
                items[n].inputName = "é"
                try roundTrip()
                items[n].text = "e\u{301}"
                items[n].inputName = "e\u{301}"
            case 1: items[n].id = items[(n + 1) % items.count].id
            case 2: items[n].modelName = nil
            case 3: items[n].recordingDuration = Double(i)
            case 4: items[n].processingDuration = nil
            case 5: items[n].mode = "Awaiting retry"
            case 6: items[n].audioFile = nil
            case 7: items[n].segments = []
            case 8: items[n].waveform = [0, 1, Float(i) / 97]
            case 9:
                items.removeLast()
                items.insert(entry(i, repeats: -7), at: 0)
            case 10:
                var changed = try Data(contentsOf: file)
                changed[600] ^= 1
                try changed.write(to: file)
            default: try Data([0x5b, 0x5d]).write(to: file)
            }
            try roundTrip()
        }
        // Equal Swift strings can have different serialized bytes. Exercise
        // inline storage, long buffers and Foundation-bridged substrings.
        for count in [0, 8, 130, 4000] {
            let prefix = String(repeating: "a中🙂", count: count)
            let bridged = (("p" + prefix + "e\u{301}") as NSString).substring(from: 1)
            let composed = prefix + "é"
            precondition(composed == bridged && !composed.utf8.elementsEqual(bridged.utf8))
            for spelling in [composed, bridged, composed] {
                items[4].text = spelling
                items[5].modelName = spelling
                items[6].audioFile = spelling
                items[7].mode = spelling
                items[8].inputName = spelling
                try roundTrip()
            }
        }
        for gap: UInt16? in [10, 100, 1000, nil] {
            items[499].inputGapMinimumMS = gap
            try roundTrip()
        }
        let before = try Data(contentsOf: file)
        items[302].processingDuration = Double.nan
        do {
            try writer.save(items, to: file)
            preconditionFailure("non-finite metadata was saved")
        } catch is EncodingError {}
        let after = try Data(contentsOf: file)
        precondition(before == after)
        let files = try FileManager.default.contentsOfDirectory(atPath: root.path)
        precondition(files == ["history.json"])
        items[302].processingDuration = nil
        try roundTrip()
        items = []
        try roundTrip()
        print(
            "PASS 500-entry streaming index, canonical spelling, damaged/stale bytes, metadata, atomic failure and retry"
        )
    }

    @MainActor
    static func startup() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("history.json")
        let archive = HistoryArchive()
        let original = entry(0, repeats: 3)
        let first = entry(1, repeats: 4)
        let second = entry(2, repeats: 5)
        archive.beginLoading(from: file) { _ in [original] }
        var writes = 0
        func save(_ items: [HistoryEntry]) {
            archive.save(items, to: file, fallback: nil) { result in
                precondition(result.error == nil && !result.fellBack)
                writes += 1
            }
        }
        save([first])
        save([second, first])
        save([second])
        await archive.flush()
        precondition(writes == 3)
        try verify(Data(contentsOf: file), [second, original])
        let initial = await archive.loaded()
        precondition(initial.entries == [original])
        archive.installed()
        save([second])
        await archive.flush()
        precondition(writes == 4)
        try verify(Data(contentsOf: file), [second])
        let bad = HistoryArchive()
        let originalData = Data([54, 33, 1, 0])
        try originalData.write(to: file)
        bad.beginLoading(from: file) { _ in throw CocoaError(.fileReadCorruptFile) }
        let broken = await bad.loaded()
        precondition(broken.unreadable)
        bad.installed()
        bad.save([second], to: file, fallback: nil) { precondition($0.error == nil) }
        await bad.flush()
        try verify(Data(contentsOf: file), [second])
        let saved = try FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: nil
        ).filter { $0.lastPathComponent.hasPrefix("history-unreadable-") }
        let recovered = try Data(contentsOf: saved[0])
        precondition(saved.count == 1 && recovered == originalData)
        print("PASS early save, early deletion, startup read barrier and damaged file preservation")
    }

    /// Before the UI can install the original rows, a save is allowed
    /// to displace one. An intermediate save is not the final retention set.
    @MainActor
    static func rollover() async throws {
        let fm = FileManager.default
        let prior = (0..<500).map { entry($0, repeats: 1) }
        let new = entry(501, repeats: 1)
        let extra = entry(502, repeats: 1)
        let original = try JSONEncoder().encode(prior)
        for run in 0..<4 {
            let undo = run.isMultiple(of: 2)
            let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? fm.removeItem(at: folder) }
            let directory = folder.appendingPathComponent("Recordings", isDirectory: true)
            try fm.createDirectory(at: directory, withIntermediateDirectories: true)
            let file = folder.appendingPathComponent("history.json")
            try original.write(to: file)
            let untouched = directory.appendingPathComponent("unrelated.wav")
            let tail = directory.appendingPathComponent(prior[499].audioFile!)
            let next = directory.appendingPathComponent(prior[498].audioFile!)
            let survivor = directory.appendingPathComponent(prior[497].audioFile!)
            for marker in [untouched, tail, next, survivor] {
                try Data([1, 2, 3, 4]).write(to: marker)
            }
            let archive = HistoryArchive()
            archive.beginLoading(from: file) {
                try JSONDecoder().decode([HistoryEntry].self, from: Data(contentsOf: $0))
            }
            var acks = 0
            func submit(_ items: [HistoryEntry]) {
                archive.save(items, to: file, fallback: nil) { result in
                    precondition(result.error == nil)
                    acks += 1
                }
            }
            submit([extra, new])
            if undo { submit([new]) }
            if run <= 1 {
                _ = await archive.loaded()
                archive.installed()
            }
            await archive.flush(final: run > 1)
            precondition(acks == (undo ? 2 : 1))
            let additions = undo ? [new] : [extra, new]
            try verify(Data(contentsOf: file), additions + prior.prefix(500 - additions.count))
            precondition(
                !fm.fileExists(atPath: tail.path), "unindexed recording survived startup rollover")
            precondition(fm.fileExists(atPath: next.path) == undo, "removed a reinstated recording")
            for file in [untouched, survivor] {
                let bytes = try Data(contentsOf: file)
                precondition(bytes == Data([1, 2, 3, 4]))
            }
        }
        print("PASS startup rollover and cancellation before install")
    }

    @MainActor
    static func deferredDelete() async throws {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: folder) }
        let files = folder.appendingPathComponent("Recordings", isDirectory: true)
        let index = folder.appendingPathComponent("history.json")
        try fm.createDirectory(at: files, withIntermediateDirectories: true)
        let removed = entry(42, repeats: 2)
        let kept = entry(43, repeats: 2)
        let path = files.appendingPathComponent(removed.audioFile!)
        let survivor = files.appendingPathComponent(kept.audioFile!)
        try Data([5]).write(to: path)
        try Data([6]).write(to: survivor)
        let archive = HistoryArchive()
        let unavailable = folder.appendingPathComponent("unavailable")
        try fm.createDirectory(at: index, withIntermediateDirectories: true)
        archive.delete([removed.audioFile!, kept.audioFile!], in: files)
        archive.save([kept], to: index, fallback: nil) { precondition($0.error != nil) }
        await archive.flush()
        precondition(fm.fileExists(atPath: path.path), "deleted recording before index commit")
        try fm.moveItem(at: index, to: unavailable)
        archive.save([kept], to: index, fallback: nil) { precondition($0.error == nil) }
        await archive.flush()
        try verify(Data(contentsOf: index), [kept])
        precondition(!fm.fileExists(atPath: path.path) && fm.fileExists(atPath: survivor.path))
        print("PASS audio cleanup waits for successful matching index")
    }

    @MainActor
    static func unsafeRemoval() async throws {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: folder) }
        let files = folder.appendingPathComponent("Recordings", isDirectory: true)
        let index = folder.appendingPathComponent("history.json")
        let name = UUID().uuidString + ".wav"
        let stranger = folder.appendingPathComponent("elsewhere", isDirectory: true)
        let marker = stranger.appendingPathComponent(name)
        try fm.createDirectory(at: stranger, withIntermediateDirectories: true)
        try Data([1]).write(to: marker)
        try fm.createSymbolicLink(at: files, withDestinationURL: stranger)
        var failures = 0
        let archive = HistoryArchive { failures += 1 }
        func save() {
            archive.save([], to: index, fallback: nil) { precondition($0.error == nil) }
        }
        archive.delete([name, "../elsewhere/" + name, "../history.json"], in: files)
        save()
        await archive.flush()
        precondition(failures == 1 && fm.fileExists(atPath: marker.path))
        try fm.removeItem(at: files)
        let directory = files.appendingPathComponent(name, isDirectory: true)
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let unrelated = directory.appendingPathComponent("unrelated")
        try Data([2]).write(to: unrelated)
        save()
        await archive.flush()
        precondition(failures == 2 && fm.fileExists(atPath: unrelated.path))
        try fm.moveItem(at: directory, to: folder.appendingPathComponent("preserved"))
        try Data([1]).write(to: files.appendingPathComponent(name))
        save()
        await archive.flush()
        precondition(
            failures == 2 && !fm.fileExists(atPath: files.appendingPathComponent(name).path))
        precondition(fm.fileExists(atPath: marker.path))
        print("PASS unsafe parent and directory removal refused, cleanup retried")
    }

    static func main() async throws {
        let args = CommandLine.arguments
        guard args.count != 1 else {
            try regressions()
            try await startup()
            try await rollover()
            try await deferredDelete()
            try await unsafeRemoval()
            try await FolderCopyTests.run()
            try await ReconnectedFolderTests.run()
            return
        }
        let count = Int(args[2])!
        let repeats = Int(args[3])!
        let trials = Int(args[4])!
        let writer = HistoryIndex()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("history.json")
        var records = (0..<count).map { entry($0, repeats: repeats) }
        print("READY")
        fflush(stdout)
        precondition(readLine() == "begin")
        var times = [Double]()
        for i in 0..<trials {
            records.insert(entry(count + i, repeats: repeats), at: 0)
            records.removeLast()
            if i % 7 == 3 {
                records[0].text = "\u{00e9}"
                records[1].text = "e\u{301}"
                records[count - 1].mode = nil
            }
            let t = DispatchTime.now().uptimeNanoseconds
            if args[1] == "stock" {
                try JSONEncoder().encode(records).write(to: file, options: .atomic)
            } else {
                try writer.save(records, to: file)
            }
            times.append(Double(DispatchTime.now().uptimeNanoseconds - t) / 1e6)
        }
        let bytes = (try FileManager.default.attributesOfItem(atPath: file.path)[.size]) as! Int
        print("DONE", bytes, times)
        fflush(stdout)
        precondition(readLine() == "verify")
        try verify(Data(contentsOf: file), records)
    }
}
