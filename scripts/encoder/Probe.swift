import CoreML
import Foundation

@main
struct Probe {
    private static func run(
        preprocessor: MLModel, encoder: MLModel, source: URL, output: URL
    ) throws {
        let data = try Data(contentsOf: source)
        let count = data.count / 4
        precondition(data.count == count * 4 && count <= 240000 && count > 0)
        let samples = try MLMultiArray(shape: [1, 240000], dataType: .float32)
        memset(samples.dataPointer, 0, samples.count * 4)
        data.withUnsafeBytes { bytes in
            _ = memcpy(samples.dataPointer, bytes.baseAddress!, bytes.count)
        }
        let length = try MLMultiArray(shape: [1], dataType: .int32)
        length[0] = NSNumber(value: min((count + 1279) / 1280 * 1280, 240000))
        let input = try MLDictionaryFeatureProvider(
            dictionary: ["audio_signal": samples, "audio_length": length])
        let prepared = try preprocessor.prediction(from: input)
        let frames = prepared.featureValue(for: "mel_length")!.multiArrayValue![0].intValue
        let width = encoder.modelDescription.outputDescriptionsByName["encoder"]!
            .multiArrayConstraint!.shape[2].intValue
        precondition((frames + 7) / 8 <= width)
        let begin = DispatchTime.now().uptimeNanoseconds
        let result = try encoder.prediction(from: prepared)
        let elapsed = DispatchTime.now().uptimeNanoseconds - begin
        let features = result.featureValue(for: "encoder")!.multiArrayValue!
        let valid = result.featureValue(for: "encoder_length")!.multiArrayValue![0].intValue
        precondition(valid > 0 && valid <= width && features.dataType == .float32)
        precondition(features.shape.map(\.intValue) == [1, 1024, width])
        let channelStride = features.strides[1].intValue
        let sampleStride = features.strides[2].intValue
        let buffer = features.dataPointer.assumingMemoryBound(to: Float.self)
        var values = [Float]()
        values.reserveCapacity(1024 * valid)
        for channel in 0..<1024 {
            for t in 0..<valid {
                let value = buffer[channel * channelStride + t * sampleStride]
                precondition(value.isFinite)
                values.append(value)
            }
        }
        try values.withUnsafeBytes { try Data($0).write(to: output) }
        print("\(elapsed) \(valid) \(width)")
        fflush(stdout)
    }

    static func main() throws {
        let args = CommandLine.arguments
        let original = URL(fileURLWithPath: args[1])
        let config = MLModelConfiguration()
        config.computeUnits = .cpuOnly
        let preprocessor = try MLModel(
            contentsOf: original.appendingPathComponent("Preprocessor.mlmodelc"),
            configuration: config)
        config.computeUnits = .cpuAndNeuralEngine
        let encoder = try MLModel(contentsOf: URL(fileURLWithPath: args[2]), configuration: config)
        print("ready")
        fflush(stdout)
        while let next = readLine() {
            try autoreleasepool {
                try run(
                    preprocessor: preprocessor, encoder: encoder,
                    source: URL(fileURLWithPath: next),
                    output: URL(fileURLWithPath: args[3]))
            }
        }
    }
}
