import Foundation

/// A cheap presence check for the menu and Stop path. This never loads a model,
/// walks a directory or replaces checksum and loader validation at install/use.
enum LocalModelAssets {
    static func file(_ url: URL, bytes: Int64? = nil) -> Bool {
        url.withUnsafeFileSystemRepresentation { path in
            var info = stat()
            guard let path, stat(path, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG,
                info.st_size > 0
            else { return false }
            // Local Sherpa imports do not declare a size.
            guard let bytes, bytes != 0 else { return true }
            return info.st_size == bytes
        }
    }

    /// Keep layout decisions alongside the loader contract in FluidAudio.
    /// Imported compiled models may use a different Core ML storage format.
    static func coreML(at root: URL, engine: String, version: String?, imported: Bool) -> Bool {
        let components: [String]
        let vocabulary: String
        if engine == "canary" {
            components = ["Preprocessor", "EncoderInt4", "DecoderInt4", "Projection"]
            vocabulary = "vocab.json"
        } else {
            vocabulary = version == "ja" ? "vocab.json" : "parakeet_vocab.json"
            switch version {
            case "tdt-ctc-110m":
                // This preprocessor includes the encoder.
                components = ["Preprocessor", "Decoder", "JointDecision"]
            case "ja":
                components = ["Preprocessor", "Encoder", "Decoderv2", "Jointerv2"]
            case "v2":
                components = ["Preprocessor", "Encoder", "Decoder", "JointDecision"]
            default:
                components = ["Preprocessor", "Encoder", "Decoder", "JointDecisionv3"]
            }
        }
        guard file(root.appendingPathComponent(vocabulary, isDirectory: false)) else {
            return false
        }
        for component in components {
            let path = root.appendingPathComponent(component + ".mlmodelc", isDirectory: true)
            guard file(path.appendingPathComponent("coremldata.bin", isDirectory: false)) else {
                return false
            }
            if !imported {
                guard file(path.appendingPathComponent("model.mil", isDirectory: false)),
                    file(path.appendingPathComponent("weights/weight.bin", isDirectory: false))
                else { return false }
            }
        }
        return true
    }
}
