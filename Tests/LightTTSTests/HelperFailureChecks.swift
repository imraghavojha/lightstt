import LightTTSCore
import LightTTSRuntime
import AppKit
import Foundation
import AVFoundation

enum LaunchTrace { static func mark(_ text: String) {} }
@main struct Checks {
    static func script(_ body: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try ("#!/bin/sh\n" + body + "\n").write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: url.path)
        return url
    }
    @MainActor static func testFailedQuit() async throws {
        let controller = AppController()
        let fm = FileManager.default
        let folder = controller.historyURL.deletingLastPathComponent()
        let blocked = folder.appendingPathComponent("Recordings")
        precondition(folder.lastPathComponent == "LightTTS-Fixture" && !fm.fileExists(atPath: folder.path))
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        try Data([3]).write(to: blocked)
        let take = HistoryEntry(text: "retained", date: Date())
        let samples: [Float] = [0, 0.5, -0.25, 0.125, 0]
        controller.recordings.commit(take, samples: samples)
        var replies: [Bool] = []
        var prompts = 0
        let delegate = AppDelegate(controller: controller, terminationReply: { replies.append($0) },
                                   unsavedDecision: {
            prompts += 1
            precondition(controller.recordings.needsRetry)
            switch prompts {
            case 1:
                precondition(replies.isEmpty)
                return .stay
            case 2:
                precondition(replies == [false])
                return .retry // Drive still unavailable.
            case 3:
                precondition(replies == [false])
                try! fm.moveItem(at: blocked, to: folder.appendingPathComponent("previous"))
                return .retry
            default: preconditionFailure("unexpected quit prompt")
            }
        })
        for attempt in 1...2 {
            precondition(delegate.applicationShouldTerminate(.shared) == .terminateLater)
            precondition(delegate.applicationShouldTerminate(.shared) == .terminateLater)
            controller.start()
            precondition(controller.state == "idle")
            for _ in 0..<5000 where replies.count < attempt { try await Task.sleep(nanoseconds: 1_000_000) }
            if attempt == 1 {
                precondition(replies == [false] && controller.recordings.needsRetry)
                controller.start()
                precondition(controller.state == "recording", "cancel quit must re-arm capture")
                controller.cancel()
            }
        }
        precondition(replies == [false, true] && prompts == 3, "termination must reply once per request")
        precondition(!controller.recordings.needsRetry, "quit allowed with unsaved audio")
        let saved = try JSONDecoder().decode([HistoryEntry].self, from: Data(contentsOf: controller.historyURL))
        // The UI fixture supplies three entries at launch. Check all four.
        precondition(saved.count == 4 && saved.first?.id == take.id && Set(saved.map(\.id)).count == 4)
        let read = try AudioFileReader.read(controller.historyAudioURL(saved[0])!)
        precondition(read == samples)
        print("failed quit, resume, repeated writes, prior history and exact audio passed")
    }

    @MainActor static func main() async throws {
        precondition(focusDisposition(role: "AXTextField", subrole: "AXSecureTextField", secureInput: false) == .secure)
        precondition(focusDisposition(role: "AXSecureTextField", subrole: nil, secureInput: false) == .secure)
        precondition(focusDisposition(role: "AXTextArea", subrole: nil, secureInput: true) == .secure)
        precondition(focusDisposition(role: "AXButton", subrole: nil, secureInput: false) == .unavailable)
        precondition(focusDisposition(role: nil, subrole: nil, secureInput: false) == .uncertain)
        precondition(focusDisposition(role: "AXTextArea", subrole: nil, secureInput: false) == .editable)
        var chunks: [String] = []
        do {
            try typeInChunks(String(repeating: "a", count: 70), expectedPID: 1, currentPID: { chunks.isEmpty ? 1 : 2 }) { chunks.append($0) }
            fatalError("expected app switch to abort typing")
        } catch FocusError.changed { precondition(chunks.count == 1 && chunks[0].count == 32) }
        let defaults = SettingsDefaults.store
        let keys = ["hotkeyCode", "hotkeyModifiers", "rightOption", "pushShortcutEnabled", "mouseShortcut"]
        let saved = keys.map { defaults.object(forKey: $0) }
        defer { for (key, value) in zip(keys, saved) { if let value { defaults.set(value, forKey: key) } else { defaults.removeObject(forKey: key) } } }
        defaults.removeObject(forKey: "hotkeyModifiers")
        defaults.set(false, forKey: "rightOption")
        defaults.set(0, forKey: "hotkeyCode")
        defaults.set(true, forKey: "pushShortcutEnabled")
        defaults.set(2, forKey: "mouseShortcut")
        let toggle = ShortcutButton(codeKey: "hotkeyCode", modifiersKey: "hotkeyModifiers", fallbackCode: 49, enabledKey: nil)
        let push = ShortcutButton(codeKey: "pushHotkeyCode", modifiersKey: "pushHotkeyModifiers", fallbackCode: 49, enabledKey: "pushShortcutEnabled")
        let mouse = MouseShortcutButton()
        precondition(toggle.title.contains("A") && mouse.title == "Mouse 3")
        defaults.removeObject(forKey: "hotkeyCode")
        defaults.set(false, forKey: "pushShortcutEnabled")
        defaults.set(-1, forKey: "mouseShortcut")
        NotificationCenter.default.post(name: .shortcutsChanged, object: nil)
        precondition(toggle.title.contains("Space") && push.title == "Disabled — record shortcut" && mouse.title == "Record shortcut", "shortcut labels must refresh immediately")
        let replyScript = try script(#"""
        exec /usr/bin/python3 -c '
        import json, os, sys, time
        out = os.fdopen(int(os.environ["LIGHTTTS_REPLY_FD"]), "wb", buffering=0)
        answered = 0
        for line in sys.stdin:
            command = json.loads(line)
            action = command["action"]
            os.write(1, b"log before\n{}\n")
            if action == "transcribe":
                body = [{}, {"text": None}, {"text": ""}, {"text": "recovered"}][answered]
                answered += 1
                out.write(json.dumps(dict(body, id=command["id"])).encode() + b"\n")
            elif action == "invalid":
                out.write(b"\xff\n")
            elif action == "oversized":
                out.write(b"x" * (17 * 1024 * 1024) + b"\n")
            else:
                out.write(b"{}\n" + json.dumps({"id":"unknown", "text":"stale"}).encode() + b"\n")
                reply = json.dumps({"id": command["id"], "text": "a" * (2 * 1024 * 1024) if action == "large" else "ok"}).encode() + b"\n"
                out.write(reply[:7]); os.write(1, b"interleaved log\n"); out.write(reply[7:] + json.dumps({"id": "after", "text": "stale"}).encode() + b"\n")
                os.write(1, b"log after without newline")
        '
        """#)
        defer { try? FileManager.default.removeItem(at: replyScript) }
        let responsive = try HelperEngine(executableURL: replyScript, warmTimeout: 10, transcribeTimeout: 10)
        let firstResponse = try await responsive.request(action: "warm")
        precondition(firstResponse == "ok")
        let largeResponse = try await responsive.request(action: "large")
        precondition(largeResponse?.count == 2 * 1024 * 1024)
        for action in ["invalid", "oversized"] {
            do { _ = try await responsive.request(action: action); fatalError("expected protocol error") }
            catch { precondition(error.localizedDescription.contains(action == "invalid" ? "UTF-8" : "too large")) }
            precondition(responsive.isRunning, "bad frame should not kill the helper")
            let recovered = try await responsive.request(action: "warm")
            precondition(recovered == "ok", "reader must recover after bad frame")
        }
        // Warm-up succeeds without a transcript. A matching transcription
        // reply must explicitly say what it produced, including real silence.
        var acceptedMissing = 0
        for _ in 0..<2 {
            do {
                _ = try await responsive.transcribe(samples: [0.25])
                acceptedMissing += 1
            } catch {
                precondition(error.localizedDescription.contains("missing text"))
            }
            precondition(responsive.isRunning)
        }
        let silent = try await responsive.transcribe(samples: [0.25])
        let recovered = try await responsive.transcribe(samples: [0.25])
        precondition(silent.isEmpty && recovered == "recovered")
        print("LAB reply.missing", [acceptedMissing, 2])
        fflush(stdout)
        guard acceptedMissing == 0 else { exit(4) }
        responsive.terminate()
        let audioScript = try script(#"""
        exec /usr/bin/python3 -c '
        import json, os, stat, struct, sys, time
        fd = int(os.environ["LIGHTTTS_PCM_FD"])
        out = int(os.environ["LIGHTTTS_REPLY_FD"])
        assert (out,fd)==(3,4)
        for line in sys.stdin:
            request = json.loads(line)
            if request["action"] == "transcribe":
                assert "audio" not in request
                frames = request["sharedFrames"]
                info = os.fstat(fd)
                assert stat.S_ISREG(info.st_mode) and info.st_nlink==0 and info.st_size==frames*4
                payload = os.pread(fd, frames * 4, 0)
                number = int(struct.unpack("<f",payload[:4])[0])
                assert payload == struct.pack("<f",number)*frames and frames == number*257
                time.sleep(.003)
                assert os.pread(fd, frames*4, 0) == payload
                os.ftruncate(fd,0)
                text = str(number)
            else:
                assert os.fstat(fd).st_size==0
                text = "cleared"
            os.write(out,json.dumps({"id":request["id"],"text":text}).encode()+b"\n")
        '
        """#)
        defer { try? FileManager.default.removeItem(at: audioScript) }
        let channel = try HelperEngine(executableURL: audioScript, transcribeTimeout: 15)
        try await withThrowingTaskGroup(of: Void.self) { submissions in
            for i in 1...48 {
                submissions.addTask {
                    let answer = try await channel.transcribe(samples: Array(repeating: Float(i), count: i * 257))
                    precondition(answer == String(i))
                }
            }
            try await submissions.waitForAll()
        }
        let cleared = try await channel.request(action:"check")
        precondition(cleared == "cleared")
        channel.terminate()
        print("48 overlapping requests isolated through private helper descriptor")
        let exitScript = try script("read line\nexit 1")
        defer { try? FileManager.default.removeItem(at: exitScript) }
        let exited = try HelperEngine(executableURL: exitScript, warmTimeout: 3)
        let exitStart = ProcessInfo.processInfo.systemUptime
        do { _ = try await exited.request(action: "warm"); fatalError("expected helper exit") }
        catch { precondition(error.localizedDescription.contains("exited unexpectedly")) }
        precondition(ProcessInfo.processInfo.systemUptime - exitStart < 2, "helper exit must wake a pending request")
        let url = try script("trap '' TERM\nwhile :; do sleep 1; done")
        defer { try? FileManager.default.removeItem(at: url) }
        let helper = try HelperEngine(executableURL: url, warmTimeout: 0.1)
        do { _ = try await helper.request(action: "warm"); fatalError("expected timeout") }
        catch { precondition(error.localizedDescription.contains("timed out")) }
        try await Task.sleep(nanoseconds: 1_500_000_000)
        precondition(!helper.isRunning, "hung helper must be killed")
        let blocked = try HelperEngine(executableURL: url, warmTimeout: 0.2)
        let writeStart = ProcessInfo.processInfo.systemUptime
        do {
            _ = try await blocked.request(action: "warm", language: String(repeating: "x", count: 2_000_000))
            fatalError("expected blocked write timeout")
        } catch { precondition(error.localizedDescription.contains("timed out")) }
        precondition(ProcessInfo.processInfo.systemUptime - writeStart < 3)
        print("blocked helper request write bounded")
        let next = try HelperEngine(executableURL: url, warmTimeout: 30)
        let task = Task { try await next.request(action: "warm") }
        try await Task.sleep(nanoseconds: 100_000_000); task.cancel()
        do { _ = try await task.value; fatalError("expected cancellation") } catch is CancellationError {}
        try await Task.sleep(nanoseconds: 1_500_000_000)
        precondition(!next.isRunning, "cancelled helper must be killed")
        let children = DispatchGroup()
        let stubborn = try HelperEngine(executableURL: url, warmTimeout: 0.2, lifetime: children)
        do { _ = try await stubborn.request(action: "warm"); fatalError("expected timeout") }
        catch { precondition(error.localizedDescription.contains("timed out")) }
        precondition(children.wait(timeout: .now()) == .timedOut, "TERM is not a reap")
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            children.notify(queue: .main) { done.resume() }
        }
        precondition(!stubborn.isRunning && children.wait(timeout: .now()) == .success)
        print("shutdown barrier waited for unresponsive child")
        let replacement = try HelperEngine(executableURL: url)
        precondition(replacement.isRunning); replacement.terminate()
        let wav = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".wav")
        defer { unsetenv("LIGHTTTS_TEST_AUDIO"); try? FileManager.default.removeItem(at: wav) }
        let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)!
        do {
            let file = try AVAudioFile(forWriting: wav, settings: format.settings)
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 160000)!
            buffer.frameLength = 160000
            buffer.floatChannelData![0].initialize(repeating: 0, count: 160000)
            try file.write(from: buffer)
        }
        setenv("LIGHTTTS_TEST_AUDIO", wav.path, 1)
        UserDefaults.standard.set(false, forKey: "pushToTalk")
        try await testFailedQuit()
        let priorWindow = UserDefaults.standard.object(forKey: "recordingWindow")
        defer { if let priorWindow { UserDefaults.standard.set(priorWindow, forKey: "recordingWindow") } else { UserDefaults.standard.removeObject(forKey: "recordingWindow") } }
        UserDefaults.standard.set("Classic", forKey: "recordingWindow")
        let original = AppController()
        precondition(UserDefaults.standard.string(forKey: "recordingWindow") == "Mini", "Classic must migrate to Mini")
        let savedCloseAfter = UserDefaults.standard.object(forKey: "closeAfterTranscription")
        defer {
            if let savedCloseAfter { UserDefaults.standard.set(savedCloseAfter, forKey: "closeAfterTranscription") }
            else { UserDefaults.standard.removeObject(forKey: "closeAfterTranscription") }
        }
        UserDefaults.standard.set(true, forKey: "closeAfterTranscription")
        // Freeze the serial preparation after delivery, then exercise a new session,
        // deletion, migration, and quit while the old recording is still pending.
        let entered = DispatchSemaphore(value: 0), release = DispatchSemaphore(value: 0)
        original.historyPreparationHook = { entered.signal(); release.wait() }
        original.showPreviewState("processing")
        let first = HistoryEntry(text: "delivered", date: Date())
        original.commitDelivered(first, samples: [Float](repeating: 0.2, count: 16000), warning: nil, copied: false)
        precondition(entered.wait(timeout: .now() + 5) == .success)
        precondition(original.state == "idle" && original.history.contains(where: { $0.id == first.id }))
        original.recordings.commit(first, samples: nil)
        precondition(original.history.filter { $0.id == first.id }.count == 1, "duplicate callback must not insert a second library row")
        original.processHistoryAgain(first)
        precondition(original.reprocessingHistoryID == first.id, "Process Again must queue behind its recording write")
        do { try original.changeHistoryFolder(FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)); fatalError("migration must wait for preparation") } catch {}
        original.start()
        precondition(original.state == "recording", "next session must start while history preparation is blocked")
        original.cancel()
        precondition(original.history.contains(where: { $0.id == first.id }), "new session cancellation must not discard delivered history")
        let second = HistoryEntry(text: "later", date: first.date.addingTimeInterval(1))
        UserDefaults.standard.set(false, forKey: "closeAfterTranscription")
        original.showPreviewState("processing")
        original.commitDelivered(second, samples: nil, warning: nil, copied: true)
        precondition(original.history.first?.id == second.id)
        precondition(original.state == "done" && original.copiedToClipboard && original.recordingPanelVisible, "copy-only completion must show feedback when close-after is disabled")
        original.toggleRecording()
        precondition(original.state == "recording", "completion feedback must not delay the next shortcut")
        original.cancel()
        original.deleteHistory(first.id)
        precondition(original.reprocessingHistoryID == nil, "deletion must remove a queued reprocess")
        original.historyPreparationHook = nil
        let third = HistoryEntry(text: "kept", date: first.date.addingTimeInterval(2))
        UserDefaults.standard.set(true, forKey: "closeAfterTranscription")
        original.showPreviewState("processing")
        original.commitDelivered(third, samples: [Float](repeating: 0.3, count: 32000), warning: nil, copied: false)
        precondition(original.state == "idle" && !original.recordingPanelVisible, "close-after must dismiss completion")
        var terminationReplies: [Bool] = []
        let delegate = AppDelegate(controller: original, terminationReply: { terminationReplies.append($0) })
        precondition(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateLater)
        try await Task.sleep(nanoseconds: 2_100_000_000)
        precondition(terminationReplies.isEmpty, "application termination must not outrun pending history after two seconds")
        release.signal()
        await original.finishQuit()
        for _ in 0..<100 where terminationReplies.isEmpty { try await Task.sleep(nanoseconds: 1_000_000) }
        precondition(terminationReplies == [true], "termination must reply once after history flush")
        let disk = try JSONDecoder().decode([HistoryEntry].self, from: Data(contentsOf: original.historyURL))
        precondition(disk.contains(where: { $0.id == second.id }) && !disk.contains(where: { $0.id == first.id }), "quit must flush deletion without resurrecting old history")
        let savedThird = disk.first { $0.id == third.id }!
        precondition(savedThird.waveform != nil && savedThird.segments != nil)
        precondition(FileManager.default.fileExists(atPath: original.historyURL.deletingLastPathComponent().appendingPathComponent("Recordings/" + third.id.uuidString + ".wav").path), "quit must flush committed audio")
        original.deleteHistory(second.id); original.deleteHistory(third.id)
        await original.finishQuit()
        precondition(!FileManager.default.fileExists(atPath: original.historyURL.deletingLastPathComponent().appendingPathComponent("Recordings/" + first.id.uuidString + ".wav").path))
        original.historyPreparationHook = nil
        print("delayed history delivery, new session, migration guard, deletion and quit checks passed")
        original.start()
        precondition(original.state == "idle", "a late command after quit must not restart capture")
        let controller = AppController()
        controller.start()
        precondition(controller.state == "recording" && controller.recordingPanelVisible)
        precondition(controller.recordingPanelJoinsSpaces)
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        precondition(controller.recordingPanelVisible)
        UserDefaults.standard.set("None", forKey: "recordingWindow")
        controller.refreshRecordingWindow()
        precondition(controller.state == "recording" && !controller.recordingPanelVisible, "None must hide the panel without stopping capture")
        let crashScript = try script("sleep 0.2\nexit 1")
        defer { try? FileManager.default.removeItem(at: crashScript) }
        let crashing = try HelperEngine(executableURL: crashScript) { Task { @MainActor in controller.fail("Speech engine exited unexpectedly. Try recording again.") } }
        let errorDeadline = DispatchTime.now() + .seconds(2)
        while controller.state != "error" && DispatchTime.now() < errorDeadline {
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        precondition(controller.state == "error" && controller.recordingPanelVisible && controller.message.contains("exited unexpectedly"), "errors must remain visible in None mode")
        controller.handleShortcut(true); controller.handleShortcut(false)
        precondition(controller.state == "recording", "next shortcut should start capture")
        controller.cancel()
        precondition(controller.state == "idle" && !controller.recordingPanelVisible, "cancel must hide the panel")
        UserDefaults.standard.set("Mini", forKey: "recordingWindow")
        for sessionState in ["processing", "loading"] {
            controller.showPreviewState(sessionState)
            precondition(controller.recordingPanelVisible)
            controller.handleShortcut(true)
            precondition(controller.state == "idle" && !controller.recordingPanelVisible, "toggle must cancel \(sessionState)")
            controller.showPreviewState(sessionState)
            controller.cancel()
            precondition(controller.state == "idle" && !controller.recordingPanelVisible, "cancel must dismiss \(sessionState)")
        }
        controller.start()
        try await Task.sleep(nanoseconds: 750_000_000)
        controller.stop()
        precondition(controller.state == "error" && controller.message.contains("silent"), "silent samples are distinct from missing input")
        controller.cancel()
        controller.start()
        precondition(controller.state == "recording", "capture must recover after silence")
        controller.cancel()
        print("silent WAV and restart passed")
        controller.fail("Test failure")
        precondition(controller.state == "error" && controller.recordingPanelVisible && controller.recordingPanelTransparent)
        try await Task.sleep(nanoseconds: 4_300_000_000)
        fputs("dismiss state=\(controller.state) visible=\(controller.recordingPanelVisible) message=\(controller.message)\n", stderr)
        precondition(controller.state == "idle" && !controller.recordingPanelVisible, "errors must dismiss without a view timer")
        controller.refreshRecordingWindow()
        precondition(!controller.recordingPanelVisible, "idle panel must remain hidden")
        withExtendedLifetime(crashing) {}
        print("helper timeout, cancellation, relaunch and capture crash checks passed")
    }
}
