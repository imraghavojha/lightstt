import AVFoundation
import Foundation
import LightTTSCore
import LightTTSRuntime

final class AudioCapture: @unchecked Sendable {
    // A HAL unit blocked inside a device driver must not block every future
    // open. This serial lane owns precisely one unit and its route listeners.
    private let io = DispatchQueue(label: "com.lighttts.microphone", qos: .userInitiated)
    private let attempt = Diagnostics.shared.context()
    private var monitor: RouteMonitor?
    private var broken = false
    private var gap = InputClock.Interval.none
    var timingGap: InputClock.Interval { lock.withLock { gap } }
    var interrupted: Bool { lock.withLock { broken } }
    private var closed = false
    private var source: HALInput?
    private let lock = NSLock()
    private var samples = CaptureStorage()
    private var stream: MicrophoneStream?
    private var active = false
    private var usesTestFile = false
    private let onLevel: (Float) -> Void
    private let inventory: InputInventory?
    private let preferDirect: Bool
    init(inventory: InputInventory? = nil, preferDirect: Bool = true, onLevel: @escaping (Float) -> Void) {
        self.inventory = inventory
        self.preferDirect = preferDirect
        self.onLevel = onLevel
    }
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
                    #if LIGHTTTS_EXERCISE
                    if file.framePosition == file.length {
                        DispatchQueue.main.async { HostedInteraction.ended += 1 }
                    }
                    #endif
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
        Diagnostics.shared.identify(.selectedRoute, expected.traceAlias, attempt: attempt)
        let unit = try HALInput(device: expected.device, queue: io, preferDirect: preferDirect, attempt: attempt) { [weak self] fault in
            self?.receive(fault: fault, disconnected: disconnected)
        }
        guard InputDevice.matches(unit.device, expected: expected, attempt: attempt), let stream = MicrophoneStream(unit.format) else {
            throw SpeechError.audio("The selected microphone is unavailable.")
        }
        monitor = RouteMonitor(route: expected, queue: io, attempt: attempt) { [weak self] in
            guard let self, self.isActive, let unit = self.source else { return }
            Diagnostics.shared.trace(.routeNotice, attempt: self.attempt)
            if !unit.healthy || !InputDevice.matches(unit.device, expected: expected, attempt: self.attempt) {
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
        #if LIGHTTTS_LIVE
        InputCost.checkDevice(unit.device)
        #endif
        guard isActive, unit.healthy, InputDevice.matches(unit.device, expected: expected, attempt: attempt) else {
            throw SpeechError.audio("The active microphone does not match the selection.")
        }
        Diagnostics.shared.trace(.captureOpened, attempt: attempt)
        let label = expected.description(in: inventory, fallback: InputDevice.name(of: expected.device))
        return InputRoute(identity: expected, name: label)
    }

    /// Live samples and the converter belong exclusively to the capture queue.
    /// The short state lock never covers a render, conversion, wait or callback.
    private func drainBuffers() -> Float? {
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
        guard isActive, let source else { return }
        if monitor?.valid(source) == false {
            if interrupt() { disconnected() }
            return
        }
        let level = drainBuffers()
        if fault || stream?.failed == true {
            if interrupt() { disconnected() }
        } else if let level { onLevel(level) }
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
    // Called on the main actor. Seal before any disk or focus lookup.
    private var submitted = false
    func seal() {
        lock.lock()
        guard !closed else { lock.unlock(); return }
        LaunchTrace.mark("capture-stop-start")
        active = false
        closed = true
        let unit = source
        lock.unlock()
        if let unit {
            let sealed = unit.seal()
            lock.withLock {
                gap = unit.timingGap
                if !sealed { broken = true }
            }
        }
    }

    private func claimSamples() -> Bool {
        seal()
        guard !submitted else { return false }
        submitted = true
        return true
    }

    // The file path is already sealed by the append lock. The actual hardware
    // path always runs behind any previously scheduled conversion.
    @MainActor func finish(_ complete: @escaping @MainActor @Sendable (PCM16k) -> Void) {
        guard claimSamples() else { complete(PCM16k(samples: [])); return }
        if usesTestFile {
            complete(finalSamples())
        } else {
            io.async { [self] in
                let result = finalSamples()
                Task { @MainActor in complete(result) }
                monitor = nil
                source = nil
            }
        }
    }

    func stop() -> PCM16k {
        guard claimSamples() else { return PCM16k(samples: []) }
        if usesTestFile { return finalSamples() }
        return io.sync {
            defer { monitor = nil; source = nil }
            return finalSamples()
        }
    }

    private func finalSamples() -> PCM16k {
        if let source {
            if monitor?.valid(source, atStop: true) == false {
                Diagnostics.shared.record(.routeFailed, attempt: attempt)
                lock.withLock { broken = true }
            }
            _ = drainBuffers()
        }
        stream?.finish(into: &samples)
        if stream?.failed == true {
            Diagnostics.shared.record(.conversionFailure, attempt: attempt)
            lock.withLock { broken = true }
        }
        #if LIGHTTTS_LIVE
        InputCost.event(5, samples.count)
        #endif
        let result = samples.take()
        #if LIGHTTTS_LIVE
        result.withSamples(InputCost.proof)
        #endif
        #if LIGHTTTS_SOURCE_AUDIT
        source?.verify(result)
        #endif
        stream = nil
        LaunchTrace.mark("capture-stop-end")
        return result
    }
}

extension CaptureStorage: MicrophoneSink {
    func store(_ frames: UnsafeBufferPointer<Float>) { append(contentsOf: frames) }
}
