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

    /// Store relative names only. Use a fresh directory descriptor per
    /// check so a replacement cannot mix assets from two different installs.
    private struct Layout {
        let imported: [String]
        let catalog: [String]

        init(_ components: [String], vocabulary: String = "parakeet_vocab.json") {
            let prefixes = components.map { $0 + ".mlmodelc/" }
            imported = [vocabulary] + prefixes.map { $0 + "coremldata.bin" }
            catalog =
                [vocabulary]
                + prefixes.flatMap {
                    [$0 + "coremldata.bin", $0 + "model.mil", $0 + "weights/weight.bin"]
                }
        }

        static let canary = Layout(
            ["Preprocessor", "EncoderInt4", "DecoderInt4", "Projection"], vocabulary: "vocab.json")
        static let compact = Layout(["Preprocessor", "Decoder", "JointDecision"])
        static let japanese = Layout(
            ["Preprocessor", "Encoder", "Decoderv2", "Jointerv2"], vocabulary: "vocab.json")
        static let v2 = Layout(["Preprocessor", "Encoder", "Decoder", "JointDecision"])
        static let standard = Layout(["Preprocessor", "Encoder", "Decoder", "JointDecisionv3"])
    }

    static func coreML(at root: URL, engine: String, version: String?, imported: Bool) -> Bool {
        let layout: Layout
        if engine == "canary" {
            layout = .canary
        } else {
            switch version {
            case "tdt-ctc-110m": layout = .compact
            case "ja": layout = .japanese
            case "v2": layout = .v2
            default: layout = .standard
            }
        }
        let paths = imported ? layout.imported : layout.catalog
        return root.withUnsafeFileSystemRepresentation { path in
            guard let path else { return false }
            let fd = open(path, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
            guard fd >= 0 else {
                if errno == ENOENT || errno == ENOTDIR { return false }
                // An execute-only directory may still allow individual reads.
                return paths.allSatisfy {
                    file(root.appendingPathComponent($0, isDirectory: false))
                }
            }
            defer { close(fd) }
            return paths.allSatisfy { relative in
                var info = stat()
                return fstatat(fd, relative, &info, 0) == 0
                    && (info.st_mode & S_IFMT) == S_IFREG && info.st_size > 0
            }
        }
    }
}
