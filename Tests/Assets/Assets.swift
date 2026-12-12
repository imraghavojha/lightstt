import Foundation

@main enum Assets {
    static func main() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: root) }
        var checks = 0
        func expect(_ result: Bool, _ message: String) {
            checks += 1
            if !result {
                print("FAIL " + message)
                exit(1)
            }
        }
        let v3 = "Preprocessor Encoder Decoder JointDecisionv3"
        let cases = [
            ("v3", v3), ("redux", v3), ("ultra", v3),
            ("v2", "Preprocessor Encoder Decoder JointDecision"),
            ("tdt-ctc-110m", "Preprocessor Decoder JointDecision"),
            ("ja", "Preprocessor Encoder Decoderv2 Jointerv2"),
            ("canary", "Preprocessor EncoderInt4 DecoderInt4 Projection"),
        ]
        for (layout, names) in cases {
            let folder = root.appendingPathComponent("é #%🎧 " + layout)
            let canary = layout == "canary"
            func complete(_ local: Bool = false) -> Bool {
                LocalModelAssets.coreML(
                    at: folder, engine: canary ? "canary" : "parakeet",
                    version: canary ? nil : layout, imported: local)
            }
            let vocab = layout == "ja" || canary ? "vocab.json" : "parakeet_vocab.json"
            let files =
                [vocab]
                + names.split(separator: " ").flatMap { name in
                    ["coremldata.bin", "weights/weight.bin", "model.mil"].map {
                        String(name) + ".mlmodelc/" + $0
                    }
                }
            let urls = files.map { folder.appendingPathComponent($0, isDirectory: false) }
            for url in urls {
                try fm.createDirectory(
                    at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            }
            expect(!complete(), "accepted empty folders")
            let some = Data([42, 10, 7])
            for url in urls { try some.write(to: url) }
            expect(complete(), "rejected complete " + layout)
            for url in urls {
                try fm.removeItem(at: url)
                expect(!complete(), "accepted missing file")
                try Data().write(to: url)
                expect(!complete(), "accepted empty file")
                try fm.removeItem(at: url)
                try fm.createDirectory(at: url, withIntermediateDirectories: false)
                expect(!complete(), "accepted directory as file")
                try fm.removeItem(at: url)
                try some.write(to: url)
                expect(complete(), "failed to recover")
            }
            let moved = root.appendingPathComponent(UUID().uuidString)
            try fm.moveItem(at: folder, to: moved)
            expect(!complete(), "cached a missing directory")
            try fm.createDirectory(at: folder, withIntermediateDirectories: false)
            expect(!complete(), "cached files after directory replacement")
            try fm.removeItem(at: folder)
            try fm.moveItem(at: moved, to: folder)
            expect(complete(), "could not reuse reinstalled model")
            for url in urls where ["model.mil", "weight.bin"].contains(url.lastPathComponent) {
                try fm.removeItem(at: url)
            }
            expect(complete(true), "import with alternative Core ML representation")
            expect(!complete(), "incomplete catalog install")
        }
        let path = root.appendingPathComponent("single")
        try Data([1, 2, 3]).write(to: path)
        expect(LocalModelAssets.file(path), "regular file")
        expect(LocalModelAssets.file(path, bytes: 0), "local file of unknown size")
        expect(LocalModelAssets.file(path, bytes: 3), "manifest length")
        expect(!LocalModelAssets.file(path, bytes: 4), "truncated file")
        expect(!LocalModelAssets.file(path, bytes: -1), "invalid length")
        expect(!LocalModelAssets.file(root), "directory as file")
        print("PASS", checks, "asset checks across", cases.count, "Core ML layouts and local files")
    }
}
