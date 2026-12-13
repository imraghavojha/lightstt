import CoreAudio
import Foundation

private final class Ticket: @unchecked Sendable {
    private static let lock = NSLock()
    private static var count = 0
    private static var delivered = 0
    init() { Self.lock.withLock { Self.count += 1 } }
    deinit { Self.lock.withLock { Self.count -= 1 } }
    @inline(never) func fired() { Self.lock.withLock { Self.delivered += 1 } }
    static var totals: [Int] {
        lock.withLock { [count, delivered] }
    }
}

private let device = AudioObjectID(kAudioObjectSystemObject)
private let destination = DispatchQueue(label: "test.listener")
private typealias Addresses = UnsafePointer<AudioObjectPropertyAddress>
private typealias Native = @convention(block) (UInt32, Addresses) -> Void
private let key = AudioObjectPropertyAddress(
    mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal,
    mElement: kAudioObjectPropertyElementMain)

private final class SwiftStored {
    let block: AudioObjectPropertyListenerBlock
    init(ticket: Ticket) { block = { _, _ in ticket.fired() } }
    @inline(never) func attach() {
        var property = key
        precondition(
            AudioObjectAddPropertyListenerBlock(device, &property, destination, block) == noErr)
    }
    deinit {
        var property = key
        precondition(
            AudioObjectRemovePropertyListenerBlock(device, &property, destination, block) == noErr)
    }
}
private final class BlockStored {
    let block: Native
    init(ticket: Ticket) { block = { _, _ in ticket.fired() } }
    @inline(never) func attach() {
        var property = key
        precondition(
            AudioObjectAddPropertyListenerBlock(device, &property, destination, block) == noErr)
    }
    deinit {
        var property = key
        precondition(
            AudioObjectRemovePropertyListenerBlock(device, &property, destination, block) == noErr)
    }
}
@main enum Probe {
    @inline(never) static func one(_ mode: Int) {
        let ticket = Ticket()
        var property = key
        switch mode {
        case 0: SwiftStored(ticket: ticket).attach()
        case 1: BlockStored(ticket: ticket).attach()
        case 2:
            precondition(
                pair_retained(device, &property, destination, { _, _ in ticket.fired() }) == 0)
        case 3:
            let block: AudioObjectPropertyListenerBlock = { _, _ in ticket.fired() }
            precondition(
                AudioObjectAddPropertyListenerBlock(device, &property, destination, block) == noErr)
            precondition(
                AudioObjectRemovePropertyListenerBlock(device, &property, destination, block)
                    == noErr)
        case 4:
            let block: Native = { _, _ in ticket.fired() }
            precondition(
                AudioObjectAddPropertyListenerBlock(device, &property, destination, block) == noErr)
            precondition(
                AudioObjectRemovePropertyListenerBlock(device, &property, destination, block)
                    == noErr)
        case 5:
            let subscription = LTHALObservation(
                object: device, property: key,
                queue: destination, handler: { _, _ in ticket.fired() })
            precondition(subscription != nil)
            withExtendedLifetime(subscription) {}
        default: fatalError()
        }
    }
    static func census() -> [Int] {
        destination.sync {}
        var values = [UInt64](repeating: 0, count: 2)
        current_totals(&values)
        return Ticket.totals + values.map(Int.init)
    }
    static func main() {
        var failed = false
        for mode in [2, 5, 0, 1, 3, 4, 4, 3, 1, 0, 2, 5] {
            let before = census()
            let began = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)
            for _ in 0..<500 { autoreleasepool { one(mode) } }
            let cpu = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) - began
            Thread.sleep(forTimeInterval: 0.25)
            let after = census()
            print("LAB listener.delta", [mode, 500] + zip(after, before).map(-) + [Int(cpu)])
            fflush(stdout)
            if [2, 5].contains(mode) && after[0] != before[0] { failed = true }
        }
        if failed { exit(61) }
    }
}
