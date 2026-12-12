import AppKit
import Foundation

@_silgen_name("growth_snapshot") private func snapshot()

/// Exercise one component at a time in the real application run loop.
/// There is no engine, hardware input or paste into another application.
@MainActor enum PageRetention {
    static func pause(_ millis: UInt64) async {
        try! await Task.sleep(nanoseconds: millis * 1_000_000)
    }
    static func require(_ value: Bool, _ code: Int) {
        if !value {
            print("PHASEFAULT", code)
            fflush(stdout)
            exit(33)
        }
    }
    static func report(_ phase: Int, _ n: Int, _ app: AppController) async {
        await app.recordings.flush()
        await pause(350)
        print("PHASE", phase, n, app.history.count)
        snapshot()
        fflush(stdout)
        if [0, 700, 1500].contains(n) {
            for _ in 0..<1600 {
                if FileManager.default.fileExists(atPath: "sampled") { break }
                await pause(50)
            }
            try! FileManager.default.removeItem(atPath: "sampled")
        }
    }
    static func run(_ app: AppController, _ menu: MenuBarController) async {
        await pause(500)
        let pcm = Array(repeating: Float(0.125), count: 16000)
        require(app.history.isEmpty, 1)
        let board = NSPasteboard.withUniqueName()
        let writer = ClipboardSession(board: board)
        var ordinal = 0
        for phase in [0, 1, 2, 3, 4, 5, 6] {
            await report(phase, 0, app)
            for i in 1...1500 {
                switch phase {
                case 0:
                    await Task.yield()
                case 1, 2, 6:
                    ordinal += 1
                    let item = HistoryEntry(
                        text: "take-\(ordinal)", date: Date(), modelName: "test",
                        recordingDuration: 1.0, processingDuration: 0.5, mode: "Voice to text")
                    app.recordings.commit(item, samples: phase == 1 ? nil : pcm)
                    await app.recordings.flush()
                    require(
                        app.history.first?.id == item.id && app.history.count == min(500, ordinal),
                        2)
                    require(app.recordings.canAcceptRecording && !app.recordings.needsRetry, 3)
                    if phase != 1 {
                        guard let latest = app.history.first, app.historyAudioURL(latest) != nil
                        else {
                            require(false, 4)
                            return
                        }
                    }
                case 3:
                    app.showPreviewState("recording")
                    require(app.recordingPanelVisible, 5)
                    await pause(3)
                    app.cancel()
                    require(!app.recordingPanelVisible && app.state == "idle", 6)
                case 4:
                    let test = "take-\(i)"
                    try! writer.write(test, allowClipboardHistory: false)
                    require(board.string(forType: .string) == test, 7)
                    await Task.yield()
                case 5:
                    app.start()
                    require(app.state == "recording" && app.recordingPanelVisible, 8)
                    await pause(4)
                    app.cancel()
                    require(!app.recordingPanelVisible && app.state == "idle", 9)
                default: exit(4)
                }
                if i % 100 == 0 {
                    await report(phase, i, app)
                }
            }
        }
        await writer.finish()
        board.releaseGlobally()
        require(app.history.count == 500 && app.history.first?.text == "take-4500", 10)
        menu.endProbe()
    }
}
