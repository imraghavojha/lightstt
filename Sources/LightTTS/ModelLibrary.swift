import AppKit
import CryptoKit
import LightTTSCore
import LightTTSRuntime
import SwiftUI

@MainActor final class ModelProgress: ObservableObject { @Published var value: Double = 0 }

@MainActor final class ModelLibrary {
    private(set) var models: [Model] = [] { willSet { onChange?() } }
    private(set) var busyModel: String? { willSet { onChange?() } }
    private(set) var modelOperation: String? { willSet { onChange?() } }
    let modelProgress = ModelProgress()
    private var downloadTask: Task<Void, Never>?
    private var revision: UInt64 = 0
    private(set) var removing: String?

    func installed(_ id: String) -> Model? {
        guard removing != id, let model = models.first(where: { $0.id == id }),
            ModelStore.exists(model)
        else { return nil }
        return model
    }

    var onChange: (() -> Void)?
    var onMessage: ((String) -> Void)?
    var canDelete: ((String) -> Bool)?
    var onInvalidation: ((String?) -> Void)?
    private var message = "" { didSet { onMessage?(message) } }

    func installCatalog(_ catalog: [Model]) {
        let ids = Set(catalog.map(\.id))
        models = catalog + models.filter { !ids.contains($0.id) }
    }

    func finishDownload() async { await downloadTask?.value }

    func importLocalModel(engine: String = "whisper", version: String = "") {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = engine != "whisper"
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard busyModel == nil else {
            message = "Wait for the current model operation to finish."
            return
        }
        let id = "custom-" + UUID().uuidString
        busyModel = id
        modelOperation = "Importing model…"
        Task {
            do {
                let model = try await Task.detached(priority: .userInitiated) {
                    () throws -> Model in
                    var model = Model(
                        id: id, name: url.lastPathComponent, engine: engine,
                        version: version.isEmpty ? nil : version)
                    if engine == "whisper" {
                        try ModelStore.importFile(url, id: id)
                    } else {
                        let isDirectory =
                            (try url.resourceValues(forKeys: [.isDirectoryKey])).isDirectory == true
                        let source =
                            isDirectory && !url.lastPathComponent.hasSuffix(".mlmodelc")
                            ? url : url.deletingLastPathComponent()
                        if engine == "sherpa" {
                            model.files = try SherpaModelFiles.requiredFiles(version).map {
                                ModelFile(
                                    path: $0, url: source.appendingPathComponent($0), size: 0,
                                    sha256: "")
                            }
                        }
                        try ModelStore.importDirectory(source, model: model)
                    }
                    return model
                }.value
                addCustom(model)
            } catch { message = error.localizedDescription }
            busyModel = nil
            modelOperation = nil
        }
    }
    func importRemoteModel(_ address: String, sha256: String) {
        let input = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolved: String
        if !input.contains("://"), input.split(separator: "/").count == 2 {
            resolved = "https://huggingface.co/\(input)/resolve/main/ggml-model.bin"
        } else {
            resolved = input
        }
        guard let url = URL(string: resolved), url.scheme?.lowercased() == "https" else {
            message = "Enter a valid HTTPS model URL or Hugging Face owner/repository."
            return
        }
        guard sha256.count == 64, sha256.allSatisfy({ $0.isHexDigit }) else {
            message = "Enter the model SHA-256."
            return
        }
        let model = Model(
            id: "custom-" + UUID().uuidString, name: url.lastPathComponent, engine: "whisper",
            url: url, sha256: sha256.lowercased())
        addCustom(model)
        download(model)
    }
    func importModelRepository(_ address: String, engine: String, version: String) {
        let value = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let raw = value.replacingOccurrences(of: "https://huggingface.co/", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let parts = raw.split(separator: "/")
        guard parts.count >= 2, (parts.count == 2 || parts[2] == "resolve" || parts[2] == "blob"),
            parts.prefix(2).allSatisfy({
                $0.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "-_.".contains($0)) }
            })
        else {
            message = "Enter a Hugging Face owner/repository or file URL."
            return
        }
        let repo = parts.prefix(2).joined(separator: "/")
        Task {
            do {
                guard let api = URL(string: "https://huggingface.co/api/models/\(repo)?blobs=true")
                else { throw SpeechError.model("Invalid repository") }
                let (data, response) = try await URLSession.shared.data(from: api)
                guard let http = response as? HTTPURLResponse,
                    (200..<300).contains(http.statusCode),
                    let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                    let revision = json["sha"] as? String,
                    let siblings = json["siblings"] as? [[String: Any]]
                else { throw SpeechError.model("Cannot read repository metadata") }
                let names: [String]
                if engine == "sherpa" {
                    names = try SherpaModelFiles.requiredFiles(version)
                } else {
                    let prefixes: [String] =
                        engine == "canary"
                        ? [
                            "EncoderInt4.mlmodelc/", "DecoderInt4.mlmodelc/",
                            "Projection.mlmodelc/", "Preprocessor.mlmodelc/",
                        ]
                        : [
                            "Encoder.mlmodelc/", "Decoder.mlmodelc/", "Decoderv2.mlmodelc/",
                            "JointDecision.mlmodelc/", "JointDecisionv3.mlmodelc/",
                            "Jointerv2.mlmodelc/", "Preprocessor.mlmodelc/",
                        ]
                    names = siblings.compactMap { $0["rfilename"] as? String }.filter { name in
                        prefixes.contains(where: { name.hasPrefix($0) })
                            || [
                                "vocab.json", "parakeet_vocab.json", "parakeet_v3_vocab.json",
                                "config.json", "metadata.json",
                            ].contains(name)
                    }
                    guard !names.isEmpty else {
                        throw SpeechError.model(
                            "Repository does not contain compatible Core ML files")
                    }
                }
                var files: [ModelFile] = []
                for name in names {
                    guard let entry = siblings.first(where: { $0["rfilename"] as? String == name }),
                        let size = (entry["size"] as? NSNumber)?.int64Value,
                        name.split(separator: "/").allSatisfy({
                            $0 != "." && $0 != ".."
                                && $0.allSatisfy {
                                    $0.isASCII && ($0.isLetter || $0.isNumber || "-_.".contains($0))
                                }
                        }),
                        let url = URL(
                            string: "https://huggingface.co/\(repo)/resolve/\(revision)/\(name)")
                    else { throw SpeechError.model("Repository is missing \(name)") }
                    var checksum = (entry["lfs"] as? [String: Any])?["sha256"] as? String
                    if checksum == nil {
                        guard size <= 2_000_000 else {
                            throw SpeechError.model("Repository is missing a checksum for \(name)")
                        }
                        let (contents, reply) = try await URLSession.shared.data(from: url)
                        guard let response = reply as? HTTPURLResponse,
                            (200..<300).contains(response.statusCode), Int64(contents.count) == size
                        else { throw SpeechError.model("Cannot read \(name)") }
                        checksum = SHA256.hash(data: contents).map { String(format: "%02x", $0) }
                            .joined()
                    }
                    guard let checksum else { throw SpeechError.model("Missing checksum") }
                    files.append(ModelFile(path: name, url: url, size: size, sha256: checksum))
                }
                var model = Model(
                    id: "custom-" + UUID().uuidString, name: repo, engine: engine, version: version)
                model.files = files
                model.size = files.reduce(0) { $0 + $1.size }
                addCustom(model)
                download(model)
            } catch { message = error.localizedDescription }
        }
    }
    func importModelManifest(_ address: String, engine: String, version: String) {
        guard let manifestURL = URL(string: address),
            ["https", "http"].contains(manifestURL.scheme?.lowercased() ?? "")
        else {
            message = "Enter an HTTP(S) manifest URL."
            return
        }
        Task {
            do {
                let (data, response) = try await URLSession.shared.data(from: manifestURL)
                guard let http = response as? HTTPURLResponse,
                    (200..<300).contains(http.statusCode), data.count <= 2_000_000
                else { throw SpeechError.model("Cannot read model manifest") }
                let files = try JSONDecoder().decode([ModelFile].self, from: data)
                guard !files.isEmpty, files.count <= 10_000,
                    files.allSatisfy({ file in
                        file.size > 0 && file.size <= 20_000_000_000 && !file.path.isEmpty
                            && file.sha256.count == 64 && file.sha256.allSatisfy(\.isHexDigit)
                            && ["https", "http"].contains(file.url.scheme?.lowercased() ?? "")
                            && !file.path.hasPrefix("/")
                            && file.path.split(separator: "/").allSatisfy {
                                $0 != "." && $0 != ".."
                            }
                    })
                else { throw SpeechError.model("Model manifest has invalid files") }
                if engine == "sherpa" {
                    let names = try Set(SherpaModelFiles.requiredFiles(version))
                    guard names.isSubset(of: Set(files.map(\.path))) else {
                        throw SpeechError.model("Manifest is missing model files")
                    }
                }
                var model = Model(
                    id: "custom-" + UUID().uuidString, name: manifestURL.lastPathComponent,
                    engine: engine, version: version)
                model.files = files
                model.size = files.reduce(0) { $0 + $1.size }
                addCustom(model)
                download(model)
            } catch { message = error.localizedDescription }
        }
    }
    func addCloudModel(
        provider: CloudProvider, name: String, address: String, key: String, fallbackID: String?
    ) throws {
        let modelName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !modelName.isEmpty, provider == .compatible || provider.models.contains(modelName)
        else { throw SpeechError.model("Choose a supported model.") }
        let endpoint: URL?
        if provider == .compatible {
            guard let url = URL(string: address.trimmingCharacters(in: .whitespacesAndNewlines)),
                url.scheme?.lowercased() == "https", url.host != nil, url.user == nil,
                url.password == nil, url.query == nil, url.fragment == nil
            else { throw SpeechError.model("Enter a valid HTTPS base URL.") }
            endpoint = url
        } else {
            endpoint = nil
        }
        let id = "custom-" + UUID().uuidString
        try CloudKeychain.save(key, id: id)
        var model = Model(id: id, name: "\(provider.title) · \(modelName)", engine: "cloud")
        model.cloudProvider = provider
        model.cloudModel = modelName
        model.cloudEndpoint = endpoint
        model.fallbackID = fallbackID
        addCustom(model)
    }
    private func addCustom(_ model: Model) {
        models.append(model)
        let custom = models.filter { $0.id.hasPrefix("custom-") }
        if let data = try? JSONEncoder().encode(custom) {
            UserDefaults.standard.set(data, forKey: "customModels")
        }
    }
    func deleteModel(_ model: Model) {
        guard busyModel == nil else { return }
        guard canDelete?(model.id) != false else {
            message = "This model is in use. Try again when the recording finishes."
            return
        }
        removing = model.id
        busyModel = model.id
        modelOperation = "Deleting model…"
        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    if ["cloud", "apple"].contains(model.engine)
                        || FileManager.default.fileExists(atPath: ModelStore.path(model).path)
                    {
                        try ModelStore.delete(model)
                    }
                }.value
                if model.id.hasPrefix("custom-") {
                    models.removeAll { $0.id == model.id }
                    let custom = models.filter { $0.id.hasPrefix("custom-") }
                    UserDefaults.standard.set(
                        try JSONEncoder().encode(custom), forKey: "customModels")
                }
                if UserDefaults.standard.string(forKey: "selectedModel") == model.id {
                    UserDefaults.standard.set(ModelDefaults.selectedModel, forKey: "selectedModel")
                }
                Diagnostics.shared.identify(
                    .modelRemoved, .init(model.id), attempt: Diagnostics.outsideTake)
                onInvalidation?(model.id)
            } catch { message = error.localizedDescription }
            removing = nil
            busyModel = nil
            modelOperation = nil
            onChange?()
        }
    }
    func cancelDownload() { downloadTask?.cancel() }

    typealias Progress = @Sendable (Double) -> Void
    typealias Transfer = @MainActor (Model, @escaping Progress) async throws -> Void

    func download(_ model: Model, using transfer: @escaping Transfer = ModelStore.download) {
        guard busyModel == nil else { return }
        revision &+= 1
        let token = revision
        busyModel = model.id
        modelProgress.value = 0
        Diagnostics.shared.identify(
            .downloadRequested, .init(model.id), attempt: Diagnostics.outsideTake)
        downloadTask = Task {
            do {
                try await transfer(model) { [weak self] value in
                    Task { @MainActor in
                        guard let self, self.revision == token,
                            self.downloadTask?.isCancelled == false,
                            value.isFinite, value > self.modelProgress.value
                        else { return }
                        self.modelProgress.value = min(value, 1)
                    }
                }
                Diagnostics.shared.identify(
                    .downloadFinished, .init(model.id), attempt: Diagnostics.outsideTake)
            } catch is CancellationError {
                Diagnostics.shared.trace(.downloadCancelled, attempt: Diagnostics.outsideTake)
                message = "Download canceled. Choose Download to try again."
            } catch {
                Diagnostics.shared.trace(.downloadFailed, attempt: Diagnostics.outsideTake)
                message = error.localizedDescription
            }
            busyModel = nil
            downloadTask = nil
            onChange?()
        }
    }

}
