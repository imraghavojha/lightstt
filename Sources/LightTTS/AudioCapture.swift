import AVFoundation
import Foundation
import LightTTSCore
import LightTTSRuntime

final class AudioCapture: @unchecked Sendable {
    // An AVAudioEngine blocked inside a device driver must not block every future
    // open. This serial lane owns precisely one engine, tap and listener group.
    private let io = DispatchQueue(label: "com.lighttts.microphone", qos: .userInitiated)
    private var monitor: RouteMonitor?
    private var broken = false
    var interrupted: Bool { lock.withLock { broken } }
    private var installed = false
    private var closed = false
    private lazy var engine = AVAudioEngine()
    private let lock = NSLock()
    private var samples: [Float] = []
    private var stream: MicrophoneStream?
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
            io.async { [self] in
                continuation.resume(with: Result { try configure(deviceUID: deviceUID, disconnected: disconnected) })
            }
        }
    }

    private func configure(deviceUID: String, disconnected: @escaping @Sendable () -> Void) throws -> InputRoute {
        guard !lock.withLock({ closed }) else { throw CancellationError() }
        let expected = try InputDevice.applySelection(to: engine, deviceUID: deviceUID)
        let node = engine.inputNode
        let format = node.outputFormat(forBus: 0)
        guard let stream = MicrophoneStream(format) else {
            throw SpeechError.audio("No microphone input available")
        }
        monitor = RouteMonitor(engine: engine, route: expected, queue: io) { [weak self] in
            guard let self, self.isActive else { return }
            guard self.engine.isRunning, self.engine.inputNode.outputFormat(forBus: 0) == format,
                  InputDevice.matches(self.engine, expected: expected) else {
                if self.interrupt() { disconnected() }
                return
            }
        }
        try lock.withLock {
            guard !closed else { throw CancellationError() }
            self.stream = stream
            active = true
        }
        installed = true
        // Let the input node negotiate its native format. Forcing a stale format during
        // a Bluetooth profile change can raise an Objective-C exception in installTap.
        node.installTap(onBus: 0, bufferSize: 1024, format: nil) { [weak self] buffer, _ in
            guard let self else { return }
            self.lock.lock()
            guard self.active else { self.lock.unlock(); return }
            let level = stream.receive(buffer, into: &self.samples)
            let failed = stream.failed
            if failed {
                self.broken = true
                self.active = false
            }
            self.lock.unlock()
            if failed { disconnected() }
            else if let level { self.onLevel(level) }
        }
        guard isActive else { throw CancellationError() }
        try engine.start()
        guard isActive, engine.isRunning, node.outputFormat(forBus: 0) == format,
              InputDevice.matches(engine, expected: expected) else {
            throw SpeechError.audio("The active microphone does not match the selection.")
        }
        return InputRoute(device: expected.device, name: InputDevice.name(of: expected.device))
    }

    private func interrupt() -> Bool {
        lock.withLock {
            guard active else { return false }
            broken = true
            active = false
            return true
        }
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
        lock.lock()
        guard !closed else { lock.unlock(); return [] }
        active = false
        closed = true
        stream?.finish(into: &samples)
        if stream?.failed == true { broken = true }
        let result = samples
        stream = nil
        samples = []
        lock.unlock()
        if !usesTestFile {
            io.async { [self] in
                monitor = nil
                guard installed else { return }
                engine.inputNode.removeTap(onBus: 0)
                engine.stop()
            }
        }
        LaunchTrace.mark("capture-stop-end")
        return result
    }
}
