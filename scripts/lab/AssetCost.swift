import Foundation

@main enum AssetCost {
    static func now() -> UInt64 {
        #if os(macOS)
            return clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        #else
            var stamp = timespec()
            precondition(clock_gettime(CLOCK_THREAD_CPUTIME_ID, &stamp) == 0)
            return UInt64(stamp.tv_sec) * 1_000_000_000 + UInt64(stamp.tv_nsec)
        #endif
    }
    static func main() throws {
        let fm = FileManager.default
        let stage = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: stage) }
        let base = stage.appendingPathComponent(
            "Library/Application Support/LightTTS/Models/parakeet-tdt-0.6b-v3")
        let checks = [
            OriginalAssets.coreML, NameAssets.coreML, LocalModelAssets.coreML,
        ]
        let count = 500
        for mode in 0...5 {
            let imported = mode == 3
            let canary = mode == 4
            let engine = canary ? "canary" : "parakeet"
            if mode > 0 {
                let entries =
                    canary
                    ? ["Preprocessor", "EncoderInt4", "DecoderInt4", "Projection"]
                    : ["Preprocessor", "Encoder", "Decoder", "JointDecisionv3"]
                let files =
                    [canary ? "vocab.json" : "parakeet_vocab.json"]
                    + entries.flatMap { prefix in
                        ["coremldata.bin", "model.mil", "weights/weight.bin"].map {
                            prefix + ".mlmodelc/" + $0
                        }
                    }
                try fm.createDirectory(at: base, withIntermediateDirectories: true)
                for filename in files.prefix(
                    mode == 1 ? 0 : mode == 5 ? files.count - 1 : files.count)
                {
                    let url = base.appendingPathComponent(filename)
                    try fm.createDirectory(
                        at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try Data([10]).write(to: url)
                }
            }
            let valid = (2...4).contains(mode)
            for k in checks.indices {
                precondition(checks[k](base, engine, "v3", imported) == valid)
            }
            for (i, order) in [
                [0, 1, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0], [0, 2, 1], [1, 0, 2],
            ].enumerated() {
                for k in order {
                    let check = checks[k]
                    let began = DispatchTime.now().uptimeNanoseconds
                    let cpu = now()
                    for _ in 0..<count {
                        precondition(check(base, engine, "v3", imported) == valid)
                    }
                    let cost = now() - cpu
                    print(
                        "LAB assets.cost",
                        [
                            mode, i, k, count, Int(cost),
                            Int(DispatchTime.now().uptimeNanoseconds - began),
                        ])
                }
            }
            if mode > 0 { try fm.removeItem(at: base) }
        }
    }
}
