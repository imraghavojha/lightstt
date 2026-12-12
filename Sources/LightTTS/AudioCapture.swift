import AVFoundation
import Foundation
import LightTTSCore
import LightTTSRuntime

final class AudioCapture: @unchecked Sendable {
    // A HAL unit blocked inside a device driver must not block every future
    // open. This serial lane owns precisely one unit and its route listeners.
    private let io = DispatchQueue(label: "com.lighttts.microphone", qos: .userInitiated)
    private var monitor: RouteMonitor?
    private var broken = false
    var interrupted: Bool { lock.withLock { broken } }
    private var closed = false
    private var source: HALInput?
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
        let expected = try InputDevice.resolve(deviceUID)
        let unit = try HALInput(device: expected.device, queue: io) { [weak self] fault in
            self?.receive(fault: fault, disconnected: disconnected)
        }
        guard InputDevice.matches(unit.device, expected: expected), let stream = MicrophoneStream(unit.format) else {
            throw SpeechError.audio("The selected microphone is unavailable.")
        }
        monitor = RouteMonitor(route: expected, queue: io) { [weak self] in
            guard let self, self.isActive, let unit = self.source else { return }
            if !unit.healthy || !InputDevice.matches(unit.device, expected: expected) {
                if self.interrupt() { disconnected() }
            }
        }
        try lock.withLock {
            guard !closed else { throw CancellationError() }
            self.stream = stream
            source = unit
            active = true
        }
        guard isActive else { throw CancellationError() }
        try unit.start()
        guard isActive, unit.healthy, InputDevice.matches(unit.device, expected: expected) else {
            throw SpeechError.audio("The active microphone does not match the selection.")
        }
        return InputRoute(device: expected.device, name: InputDevice.name(of: expected.device))
    }

    /// The consumer and Stop share this lock. The HAL render callback never acquires it.
    private func drainLocked() -> Float? {
        guard let source, let stream else { return nil }
        var level: Float?
        source.drain { buffer in
            if let value = stream.receive(buffer, into: &samples) {
                level = max(value, level ?? 0)
            }
        }
        return level
    }

    private func receive(fault: Bool, disconnected: @Sendable () -> Void) {
        lock.lock()
        guard active else { lock.unlock(); return }
        let level = drainLocked()
        let failed = fault || stream?.failed == true
        if failed {
            broken = true
            active = false
        }
        lock.unlock()
        if failed { disconnected() }
        else if let level { onLevel(level) }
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
        let rms = MicrophoneStream.meter(chunk.baseAddress!, count: chunk.count)
        onLevel(min(1, rms * 8))
    }
    var isActive: Bool { lock.lock(); defer { lock.unlock() }; return active }
    func stop() -> [Float] {
        LaunchTrace.mark("capture-stop-start")
        lock.lock()
        guard !closed else { lock.unlock(); return [] }
        active = false
        closed = true
        if let source {
            if !source.seal() { broken = true }
            _ = drainLocked()
        }
        stream?.finish(into: &samples)
        if stream?.failed == true { broken = true }
        let result = samples
        stream = nil
        samples = []
        lock.unlock()
        if !usesTestFile {
            io.async { [self] in
                monitor = nil
                // Never stop or dispose the unit on the UI or render thread.
                source = nil
            }
        }
        LaunchTrace.mark("capture-stop-end")
        return result
    }
}
