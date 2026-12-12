import AVFoundation
import Foundation
import LightTTSCore
import LightTTSRuntime

final class AudioCapture: @unchecked Sendable {
    private static let io = DispatchQueue(label: "com.lighttts.microphone", qos: .userInitiated)
    private var observer: NSObjectProtocol?
    private var installed = false
    private var closed = false
    private lazy var engine = AVAudioEngine()
    private let lock = NSLock()
    private var samples: [Float] = []
    private var active = false
    private var usesTestFile = false
    private let onLevel: (Float) -> Void
    init(onLevel: @escaping (Float) -> Void) { self.onLevel = onLevel }
    func start(deviceUID: String? = nil) throws {
        if let path = ProcessInfo.processInfo.environment["LIGHTTTS_TEST_AUDIO"], !path.isEmpty {
            let file = try AVAudioFile(forReading: URL(fileURLWithPath: path))
            let format = file.processingFormat
            guard format.sampleRate == 16000, format.channelCount == 1, format.commonFormat == .pcmFormatFloat32 else {
                throw SpeechError.audio("Test audio must be a 16 kHz mono WAV file.")
            }
            usesTestFile = true
            lock.lock(); active = true; lock.unlock()
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024) else { return }
                while let self {
                    self.lock.lock(); let running = self.active; self.lock.unlock()
                    guard running else { return }
                    do { try file.read(into: buffer, frameCount: 1024) } catch { return }
                    guard buffer.frameLength > 0, let data = buffer.floatChannelData?[0] else { return }
                    self.append(UnsafeBufferPointer(start: data, count: Int(buffer.frameLength)))
                    Thread.sleep(forTimeInterval: Double(buffer.frameLength) / 16000)
                }
            }
            return
        }
        throw SpeechError.audio("Expected a test audio file.")
    }

    func open(deviceUID: String, disconnected: @escaping @Sendable () -> Void) async throws -> InputRoute {
        try await withCheckedThrowingContinuation { continuation in
            Self.io.async { [self] in
                continuation.resume(with: Result { try configure(deviceUID: deviceUID, disconnected: disconnected) })
            }
        }
    }

    private func configure(deviceUID: String, disconnected: @escaping @Sendable () -> Void) throws -> InputRoute {
        guard !lock.withLock({ closed }) else { throw CancellationError() }
        let expected = try InputDevice.applySelection(to: engine, deviceUID: deviceUID)
        let node = engine.inputNode; let format = node.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0, let target = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false), let converter = AVAudioConverter(from: format, to: target) else { throw SpeechError.audio("No microphone input available") }
        try lock.withLock {
            guard !closed else { throw CancellationError() }
            active = true
        }
        installed = true
        node.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let self, let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: AVAudioFrameCount(ceil(Double(buffer.frameLength) * 16000 / format.sampleRate)) + 32) else { return }
            var supplied = false; var error: NSError?
            converter.convert(to: output, error: &error) { _, status in if supplied { status.pointee = .noDataNow; return nil }; supplied = true; status.pointee = .haveData; return buffer }
            guard error == nil, let data = output.floatChannelData?[0] else { return }
            self.append(UnsafeBufferPointer(start: data, count: Int(output.frameLength)))
        }
        try engine.start()
        guard InputDevice.matches(engine, expected: expected) else {
            throw SpeechError.audio("The active microphone does not match the selection.")
        }
        observer = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { [weak self] _ in
            Self.io.async { [weak self] in
                guard let self, self.isActive else { return }
                if !self.engine.isRunning || !InputDevice.matches(self.engine, expected: expected) {
                    disconnected()
                }
            }
        }
        return InputRoute(device: expected, name: InputDevice.name(of: expected))
    }
    private func append(_ chunk: UnsafeBufferPointer<Float>) {
        guard !chunk.isEmpty else { return }
        lock.lock()
        guard active else { lock.unlock(); return }
        samples.append(contentsOf: chunk)
        lock.unlock()
        let rms = sqrt(chunk.reduce(Float(0)) { $0 + $1 * $1 } / Float(max(chunk.count, 1)))
        onLevel(min(1, rms * 8))
    }
    var isActive: Bool { lock.lock(); defer { lock.unlock() }; return active }
    func stop() -> [Float] {
        LaunchTrace.mark("capture-stop-start")
        lock.lock(); active = false; closed = true; let result = samples; samples = []; lock.unlock()
        if !usesTestFile {
            Self.io.async { [self] in
                if let observer { NotificationCenter.default.removeObserver(observer) }
                guard installed else { return }
                engine.inputNode.removeTap(onBus: 0)
                engine.stop()
            }
        }
        LaunchTrace.mark("capture-stop-end")
        return result
    }
}
