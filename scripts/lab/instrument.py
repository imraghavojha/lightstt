"""Time the pinned dependency in a temporary source tree. No release feature flags."""
from pathlib import Path
import os
import sys

if os.getenv('RUNNER_ENVIRONMENT') != 'github-hosted':
    sys.exit('Disposable runners only')

pin = '6b516c3dbf6275cff692ea38bed2bd5764ea74cd'
manifest = Path('Package.swift')
code = manifest.read_text()
source = f'.package(url: "https://github.com/FluidInference/FluidAudio.git", revision: "{pin}")'
assert code.count(source) == 1
manifest.write_text(code.replace(source, '.package(path: "FluidAudio")'))
tdt = Path('FluidAudio/Sources/FluidAudio/ASR/Parakeet/SlidingWindow/TDT')
pipeline = tdt / 'AsrManager+Pipeline.swift'
code = pipeline.read_text()
for anchor, prefix in [
    ('let preprocessorInput = try await preparePreprocessorInput', 'let beforeMel = DispatchTime.now().uptimeNanoseconds'),
    ('let encoderOutputProvider: MLFeatureProvider', 'let beforeEncoder = DispatchTime.now().uptimeNanoseconds'),
    ('let hypothesis = try await tdtDecodeWithTimings', 'let beforeDecoder = DispatchTime.now().uptimeNanoseconds'),
    ('return (hypothesis, encoderSequenceLength)', r'''let end = DispatchTime.now().uptimeNanoseconds
            let marker = "v3-stage-ns \(beforeEncoder-beforeMel) \(beforeDecoder-beforeEncoder) \(end-beforeDecoder)\n"
            FileHandle.standardError.write(Data(marker.utf8))'''),
]:
    assert code.count(anchor) == 1, anchor
    code = code.replace(anchor, prefix + '\n            ' + anchor)
pipeline.write_text(code)

engine = Path('Sources/LightTTSInference/Engines.swift')
code = engine.read_text()
before = '''        } else { models = try await AsrModels.load(from: directory, version: variant) }
        let manager = AsrManager(config: .default)'''
after = r'''        } else {
            ModelHub.offlineMode = true
            let available = MLModel.availableComputeDevices.map { device -> String in
                switch device {
                case .cpu: "cpu"
                case .gpu: "gpu"
                case .neuralEngine: "ane"
                @unknown default: "other"
                }
            }
            fputs("v3-devices \(available.joined(separator: ","))\n", stderr)
            let mode = ProcessInfo.processInfo.environment["V3_PROBE"]!
            let config = AsrModels.defaultConfiguration()
            if mode == "cpu" { config.computeUnits = .cpuOnly }
            if mode == "local" {
                models = try AsrModels.loadLocal(from: directory, version: variant, configuration: config)
            } else {
                models = try await AsrModels.load(from: directory, configuration: config, version: variant)
            }
        }
        let limit = ProcessInfo.processInfo.environment["V3_PROBE"] == "serial" ? 1 : ASRConfig.default.parallelChunkConcurrency
        let manager = AsrManager(config: ASRConfig(parallelChunkConcurrency: limit))'''
assert code.count(before) == 1
engine.write_text(code.replace(before, after))
