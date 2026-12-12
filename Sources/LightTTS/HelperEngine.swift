import Foundation
import Darwin
import LightTTSCore
import LightTTSRuntime

private struct HelperCommand: Codable { let id: String; let action: String; var model: Model? = nil; var sharedFrames: Int? = nil; var language: String? = nil }
private struct HelperReply: Codable { let id: String; let text: String?; let error: String? }
private struct ReplyProtocolError: LocalizedError { let message: String; var errorDescription: String? { message } }

final class HelperEngine: TranscriptionEngine, @unchecked Sendable {
    private let process: HelperProcess
    private var replyBuffer = Data()
    private var scannedReplyBytes = 0
    private var discardingOversizedReply = false
    private let input = Pipe()
    private let output = Pipe()
    private let requests = DispatchQueue(label: "com.lighttts.helper.requests", qos: .userInitiated)
    private let pcm: FileHandle
    private let warmTimeout: TimeInterval
    private let transcribeTimeout: TimeInterval
    init(executableURL: URL? = nil, warmTimeout: TimeInterval = 120, transcribeTimeout: TimeInterval = 300, lifetime: DispatchGroup? = nil, onCrash: @escaping @Sendable () -> Void = {}) throws {
        self.warmTimeout = warmTimeout; self.transcribeTimeout = transcribeTimeout
        pcm = try PCMExchange.anonymousFile(in: FileManager.default.temporaryDirectory)
        let executable = executableURL ?? Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/LightTTSEngine")
        let writer = input.fileHandleForWriting.fileDescriptor
        guard fcntl(writer, F_SETNOSIGPIPE, 1) == 0,
              fcntl(writer, F_SETFL, O_NONBLOCK) == 0 else { throw POSIXError(.EIO) }
        let command = input.fileHandleForReading.fileDescriptor
        let reply = output.fileHandleForWriting.fileDescriptor
        let audio = pcm.fileDescriptor
        process = try HelperProcess(spawn: {
            try HelperLauncher.spawn(executable, command: command, reply: reply, audio: audio)
        }, lifetime: lifetime, onUnexpectedExit: onCrash)
        try? input.fileHandleForReading.close()
        try? output.fileHandleForWriting.close()
        LaunchTrace.mark("helper-spawned")
    }
    deinit { terminate() }
    var isRunning: Bool { process.isRunning }
    func terminate() {
        guard process.terminate() else { return }
        // The request queue owns the descriptor until its last poll has returned.
        let writer = input.fileHandleForWriting
        requests.async { try? writer.close() }
    }
    static func load(_ model: Model, language: String = "en", lifetime: DispatchGroup, onCrash: @escaping @Sendable () -> Void = {}) async throws -> HelperEngine {
        try Task.checkCancellation()
        let helper = try HelperEngine(lifetime: lifetime, onCrash: onCrash)
        LaunchTrace.mark("model-load-start")
        _ = try await helper.request(action: "warm", model: model, language: language)
        LaunchTrace.mark("model-load-finished")
        return helper
    }
    func transcribe(samples: [Float]) async throws -> String {
        try await transcribe(PCM16k(samples: samples))
    }
    func transcribe(_ samples: PCM16k) async throws -> String {
        guard !samples.isEmpty else { throw SpeechError.audio("Missing audio") }
        return try await request(action: "transcribe", samples: samples) ?? ""
    }
    func request(action: String, model: Model? = nil, samples: PCM16k? = nil, language: String? = nil) async throws -> String? {
        do { return try await performRequest(action: action, model: model, samples: samples, language: language) }
        catch { if !(error is ReplyProtocolError) { terminate() }; if Task.isCancelled { throw CancellationError() }; throw error }
    }
    private func writeCommand(_ command: Data, action: String, deadline: TimeInterval) throws {
        let fd = input.fileHandleForWriting.fileDescriptor
        try command.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) in
            var offset = 0
            while offset < buffer.count {
                let remaining = deadline - ProcessInfo.processInfo.systemUptime
                guard remaining > 0 else { throw SpeechError.model("Speech engine \(action) timed out. Try recording again.") }
                guard !process.stopRequested else { throw CancellationError() }
                var descriptor = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
                let ready = poll(&descriptor, 1, Int32(min(remaining * 1000 + 1, Double(Int32.max))))
                if ready == 0 || (ready < 0 && errno == EINTR) { continue }
                guard ready > 0 else { throw POSIXError(.EIO) }
                let count = Darwin.write(fd, buffer.baseAddress!.advanced(by: offset), buffer.count - offset)
                if count < 0 && (errno == EINTR || errno == EAGAIN) { continue }
                guard count > 0 else { throw SpeechError.model("Speech engine exited unexpectedly. Try recording again.") }
                offset += count
            }
        }
    }
    private func performRequest(action: String, model: Model?, samples: PCM16k?, language: String?) async throws -> String? {
        try Task.checkCancellation()
        let id = UUID().uuidString
        let command = try JSONEncoder().encode(HelperCommand(id: id, action: action, model: model, sharedFrames: samples?.count, language: language)) + Data([10])
        let timeout = action == "warm" ? warmTimeout : transcribeTimeout
        let deadline = ProcessInfo.processInfo.systemUptime + timeout
        let result: HelperReply = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                requests.async { [self] in
                    do {
                        guard isRunning else { throw SpeechError.model("Speech engine exited unexpectedly. Try recording again.") }
                        // Keep one writer and one reader. Do not reuse the file until
                        // this request's reply has been consumed or the helper has exited.
                        if let samples {
                            LaunchTrace.mark("pcm-write-start")
                            try samples.withSamples { frames in
                                try PCMExchange.write(frames, to: pcm.fileDescriptor) {
                                    guard !self.process.stopRequested else { throw CancellationError() }
                                    guard ProcessInfo.processInfo.systemUptime < deadline else {
                                        throw SpeechError.model("Audio transfer timed out. Try recording again.")
                                    }
                                }
                            }
                            LaunchTrace.mark("pcm-write-end")
                        }
                        defer {
                            if samples != nil { _ = ftruncate(pcm.fileDescriptor, 0) }
                        }
                        LaunchTrace.mark("helper-request-write-start")
                        try writeCommand(command, action: action, deadline: deadline)
                        LaunchTrace.mark("helper-request-write-end")
                        let fd = output.fileHandleForReading.fileDescriptor
                        var bytes = [UInt8](repeating: 0, count: 16384)
                        while true {
                            guard ProcessInfo.processInfo.systemUptime < deadline else {
                                throw SpeechError.model("Speech engine \(action) timed out. Try recording again.")
                            }
                            let scanStart = replyBuffer.index(replyBuffer.startIndex, offsetBy: scannedReplyBytes)
                            if let newline = replyBuffer[scanStart...].firstIndex(of: 10) {
                                let line = Data(replyBuffer[..<newline])
                                replyBuffer.removeSubrange(...newline)
                                scannedReplyBytes = 0
                                if discardingOversizedReply || line.count > 16 * 1024 * 1024 {
                                    discardingOversizedReply = false
                                    throw ReplyProtocolError(message: "Speech engine reply is too large.")
                                }
                                guard String(data: line, encoding: .utf8) != nil else {
                                    throw ReplyProtocolError(message: "Speech engine reply is not valid UTF-8.")
                                }
                                guard let reply = try? JSONDecoder().decode(HelperReply.self, from: line) else {
                                    NSLog("Ignoring malformed speech engine reply")
                                    continue
                                }
                                guard reply.id == id else { NSLog("Ignoring speech engine reply with unknown id"); continue }
                                LaunchTrace.mark("helper-reply-received")
                                continuation.resume(returning: reply)
                                break
                            }
                            scannedReplyBytes = replyBuffer.count
                            if replyBuffer.count > 16 * 1024 * 1024 || discardingOversizedReply {
                                replyBuffer.removeAll(keepingCapacity: false); scannedReplyBytes = 0; discardingOversizedReply = true
                            }
                            let remaining = deadline - ProcessInfo.processInfo.systemUptime
                            guard remaining > 0 else { throw SpeechError.model("Speech engine \(action) timed out. Try recording again.") }
                            var descriptor = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
                            let ready = poll(&descriptor, 1, Int32(min(remaining * 1000 + 1, Double(Int32.max))))
                            if ready < 0 { if errno == EINTR { continue }; throw SpeechError.model("Speech engine reply failed. Try recording again.") }
                            if ready == 0 { continue }
                            let count = read(fd, &bytes, bytes.count)
                            if count < 0 && errno == EINTR { continue }
                            guard count > 0 else { throw SpeechError.model("Speech engine exited unexpectedly. Try recording again.") }
                            replyBuffer.append(contentsOf: bytes.prefix(count))
                        }
                    } catch { continuation.resume(throwing: error) }
                }
            }
        } onCancel: { self.terminate() }
        try Task.checkCancellation()
        if let error = result.error { throw SpeechError.model(error) }
        return result.text
    }
}
