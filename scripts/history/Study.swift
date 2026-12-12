import Foundation
@main
struct Study {
    static func entry(_ n: Int, repeats: Int) -> HistoryEntry {
        var record = HistoryEntry(
            text: String(n) + "\n"
                + String(
                    repeating: "Words e\u{301} 🎵 \"test\" \\ // [], : { } . dictation проверка 资料",
                    count: repeats),
            date: Date(timeIntervalSinceReferenceDate: 800000000 + Double(n)))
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
    static func main() throws {
        let args = CommandLine.arguments
        let count = Int(args[2])!
        let repeats = Int(args[3])!
        let trials = Int(args[4])!
        let renderer = Batch(args[1])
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
            let data = try renderer.encode(records, from: file)
            try data.write(to: file, options: .atomic)
            times.append(Double(DispatchTime.now().uptimeNanoseconds - t) / 1e6)
        }
        let bytes = (try FileManager.default.attributesOfItem(atPath: file.path)[.size]) as! Int
        print("DONE", bytes, times)
        fflush(stdout)
        precondition(readLine() == "verify")
        func verify(_ data: Data, _ intended: [HistoryEntry]) throws {
            let loaded = try JSONDecoder().decode([HistoryEntry].self, from: data)
            precondition(loaded.count == intended.count && zip(loaded, intended).allSatisfy(same))
        }
        try verify(Data(contentsOf: file), records)
        let collision = records[0].id
        records[0].text = "\u{00e9}"
        try renderer.encode(records, from: file).write(to: file, options: .atomic)
        records[0].text = "e\u{301}"
        records[1].id = collision
        records[count - 1].text = "\\,}😀\n[]"
        try verify(renderer.encode(records, from: file), records)
        try Data(repeating: 32, count: bytes).write(to: file)
        try verify(renderer.encode(records, from: file), records)
    }
}
