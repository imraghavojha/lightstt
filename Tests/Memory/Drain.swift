import Foundation

// Run outside XCTest so the leak check sees application objects without
// the test runner's process-lifetime suite and expectation allocations.
@MainActor private final class Suspended: CaptureDriver {
    var reply: (@MainActor @Sendable (PCM16k) -> Void)?
    func start(deviceUID: String, onLevel: @escaping @Sendable (Float) -> Void) {}
    func stop() -> PCM16k { preconditionFailure() }
    func finish(_ completion: @escaping @MainActor @Sendable (PCM16k) -> Void) {
        reply = completion
    }
}
@MainActor private final class Factory: CaptureDriverFactory {
    weak var last: Suspended?
    func makeDriver() -> any CaptureDriver {
        let next = Suspended()
        last = next
        return next
    }
}

@MainActor private final class Receiver {
    var audio: CapturedAudio?
    func accept(_ value: CapturedAudio?) {
        precondition(audio == nil && value != nil)
        audio = value
    }
}

@main @MainActor enum Drain {
    @inline(never) private static func one(_ i: Int, _ service: CaptureService, _ factory: Factory)
        throws
    {
        try service.start(deviceUID: "") { _ in preconditionFailure() }
        let current = factory.last!
        let receiver = Receiver()
        service.finish(receiver.accept)
        let late = current.reply!
        let storage = CaptureStorage(reserve: 512)
        let count = 1 + i % 1024
        let samples = [Float](repeating: Float(i % 11) / 16, count: count)
        samples.withUnsafeBufferPointer { storage.append(contentsOf: $0) }
        samples.withUnsafeBufferPointer { storage.append(contentsOf: $0) }
        let pcm = storage.take()
        precondition(pcm.count == count * 2)
        switch i % 4 {
        case 0: service.cancel()
        case 1:
            try service.start(deviceUID: "") { _ in preconditionFailure() }
            service.cancel()
        default:
            late(pcm)
            precondition(receiver.audio?.pcm == pcm)
        }
        late(PCM16k(samples: [1]))
        if i % 4 < 2 { precondition(receiver.audio == nil) }
    }

    // Positive control uses a deliberate, isolated reference cycle.
    private final class Node { var next: Node? }
    @inline(never) private static func cycle() {
        let one = Node()
        let other = Node()
        one.next = other
        other.next = one
    }

    static func main() throws {
        if CommandLine.arguments.contains("--inject") {
            cycle()
            return
        }
        let factory = Factory()
        let service = CaptureService(factory: factory)
        for i in 0..<100_000 {
            try one(i, service, factory)
            precondition(factory.last == nil)
        }
        print("PASS 100000 capture, retire, restart and repeated callback lifetimes")
    }
}
