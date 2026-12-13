import Foundation
import Darwin
import Speech
import FluidAudio
import LightTTSCore
import LightTTSInference

@main struct Helper {
    static func main() async {
        guard dup2(STDERR_FILENO, STDOUT_FILENO) >= 0 else { exit(1) }
        if CommandLine.arguments.count == 4 && CommandLine.arguments[1] == "download" {
            do {
                _ = try await AsrModels.download(
                    to: URL(fileURLWithPath: CommandLine.arguments[2]),
                    version: CommandLine.arguments[3] == "v2" ? .v2 : .v3)
                return
            } catch {
                fputs("\(error)\n", stderr)
                exit(1)
            }
        }
        if (3...4).contains(CommandLine.arguments.count)
            && CommandLine.arguments[1] == "download-model"
        {
            do {
                let model = try JSONDecoder().decode(
                    Model.self, from: Data(CommandLine.arguments[2].utf8))
                let destination: URL
                if CommandLine.arguments.count == 4 {
                    guard let id = UUID(uuidString: CommandLine.arguments[3]) else { exit(1) }
                    destination = ModelStore.path(model, staging: id)
                } else {
                    destination = ModelStore.path(model)
                }
                if model.engine == "apple" {
                    guard #available(macOS 26, *),
                        let locale = await SpeechTranscriber.supportedLocale(
                            equivalentTo: Locale.current)
                    else { throw SpeechError.model("Apple Speech unavailable") }
                    let transcriber = SpeechTranscriber(locale: locale, preset: .transcription)
                    if let request = try await AssetInventory.assetInstallationRequest(supporting: [
                        transcriber
                    ]) {
                        try await request.downloadAndInstall()
                    }
                    guard await AssetInventory.status(forModules: [transcriber]) == .installed
                    else { throw SpeechError.model("Apple Speech assets unavailable") }
                    try Data().write(
                        to: ModelStore.directory.appendingPathComponent(".apple-speech-installed"),
                        options: .atomic)
                } else if model.engine == "canary" {
                    let downloaded = try await CanaryModels.download()
                    try FileManager.default.copyItem(at: downloaded, to: destination)
                } else if ["redux", "ultra", "tdt-ctc-110m", "ja"].contains(model.version ?? "") {
                    let repo: Repo =
                        model.version == "redux"
                        ? .parakeetRedux
                        : model.version == "ultra"
                            ? .parakeetUltra
                            : model.version == "ja" ? .parakeetJa : .parakeetTdtCtc110m
                    try await ModelHub.download(
                        repo, to: destination.deletingLastPathComponent())
                } else {
                    _ = try await AsrModels.download(
                        to: destination,
                        version: try InferenceParakeetVariant.resolve(model.version))
                }
                return
            } catch {
                fputs("\(error)\n", stderr)
                exit(1)
            }
        }
        guard let value = ProcessInfo.processInfo.environment["LIGHTTTS_REPLY_FD"],
            let fd = Int32(value), fd > 2
        else {
            fputs("Missing helper reply descriptor\n", stderr)
            exit(1)
        }
        let replyChannel = FileHandle(fileDescriptor: fd, closeOnDealloc: false)
        let privatePCM = ProcessInfo.processInfo.environment["LIGHTTTS_PCM_FD"] == "4" && fd != 4
        var engine: (any TranscriptionEngine)?
        while let line = readLine(), let data = line.data(using: .utf8) {
            guard let command = try? JSONDecoder().decode(Command.self, from: data) else {
                continue
            }
            trace("helper-received-\(command.action)")
            var response = Reply(id: command.id, text: nil, error: nil)
            // Only a Diagnostics command requests phase durations. Return
            // numeric elapsed times on the private reply pipe, never stdout.
            let measured = command.measure == true
            func start() -> UInt64? { measured ? DispatchTime.now().uptimeNanoseconds : nil }
            func elapsed(_ stamp: UInt64?) -> UInt64? {
                stamp.map { (DispatchTime.now().uptimeNanoseconds - $0) / 1000 }
            }
            do {
                switch command.action {
                case "warm":
                    let loading = start()
                    defer { response.warmUS = elapsed(loading) }
                    guard let model = command.model else {
                        throw SpeechError.model("Missing model")
                    }
                    #if DEBUG
                        if ProcessInfo.processInfo.environment["LIGHTTTS_MOCK_CLOUD"] == "1",
                            model.engine == "cloud"
                        {
                            let config = URLSessionConfiguration.ephemeral
                            config.protocolClasses = [HelperMockCloudProtocol.self]
                            engine = try await InferenceFactory.engine(
                                for: model, cloudKey: "unit-test-key",
                                cloudSession: URLSession(configuration: config),
                                canaryLanguage: command.language ?? "en")
                        } else {
                            engine = try await InferenceFactory.engine(
                                for: model, canaryLanguage: command.language ?? "en")
                        }
                    #else
                        engine = try await InferenceFactory.engine(
                            for: model, canaryLanguage: command.language ?? "en")
                    #endif
                case "transcribe":
                    guard let engine else { throw SpeechError.model("Engine is not ready") }
                    let reading = start()
                    trace("helper-pcm-read-start")
                    let samples: [Float]
                    if let frames = command.sharedFrames {
                        guard privatePCM, command.audio == nil else {
                            throw SpeechError.audio("Invalid audio transfer")
                        }
                        samples = try PCMExchange.read(frames: frames, from: 4)
                    } else if let path = command.audio {
                        // Standalone CLI clients still use a path.
                        let data = try Data(
                            contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe)
                        guard data.count % MemoryLayout<Float>.size == 0 else {
                            throw SpeechError.audio("Invalid PCM data")
                        }
                        samples = data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
                    } else {
                        throw SpeechError.audio("Missing PCM data")
                    }
                    trace("helper-pcm-read-end")
                    #if LIGHTTTS_EXERCISE
                        try HelperFault.check(samples)
                    #endif
                    response.readUS = elapsed(reading)
                    let inference = start()
                    defer { response.inferenceUS = elapsed(inference) }
                    trace("helper-inference-start")
                    response.text = try await engine.transcribe(samples: samples)
                    trace("helper-inference-end")
                default: throw SpeechError.model("Unknown helper command")
                }
            } catch { response.error = error.localizedDescription }
            if let result = try? JSONEncoder().encode(response) {
                try? replyChannel.write(contentsOf: result + Data([10]))
            }
        }
    }
}
private let traceEnabled = ProcessInfo.processInfo.environment["LIGHTTTS_TRACE"] == "1"
func trace(_ stage: String) {
    if traceEnabled { fputs("LightTTS trace: \(stage) mach=\(mach_absolute_time())\n", stderr) }
}
struct Command: Codable {
    let id: String
    let action: String
    var model: Model?
    var audio: String?
    var sharedFrames: Int?
    var language: String?
    var measure: Bool?
}
struct Reply: Codable {
    let id: String
    var text: String?
    var error: String?
    var readUS: UInt64?
    var inferenceUS: UInt64?
    var warmUS: UInt64?
}
