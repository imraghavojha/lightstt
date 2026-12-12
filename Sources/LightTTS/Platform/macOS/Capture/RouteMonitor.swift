import Foundation
import CoreAudio
import LightTTSRuntime

/// Event-driven readback, held only by an active capture. A callback is a reason to
/// re-check the Audio Unit. It does not prove that a particular route changed.
final class RouteMonitor {
    private let queue: DispatchQueue
    private let listener: AudioObjectPropertyListenerBlock
    private let route: RouteIdentity
    private var nextCheck: UInt64?

    private var installed: [(AudioObjectID, AudioObjectPropertyAddress)] = []

    init(
        route: RouteIdentity, queue: DispatchQueue,
        changed: @escaping @Sendable () -> Void
    ) {
        self.queue = queue
        self.route = route
        listener = { _, _ in changed() }
        let system = AudioObjectID(kAudioObjectSystemObject)
        listen(system, kAudioHardwarePropertyDevices)
        if route.followsDefault { listen(system, kAudioHardwarePropertyDefaultInputDevice) }
        listen(route.device, kAudioDevicePropertyDeviceIsAlive)
        listen(route.device, kAudioDevicePropertyStreams, scope: kAudioDevicePropertyScopeInput)
        listen(route.device, kAudioDevicePropertyNominalSampleRate)
    }

    private func listen(
        _ object: AudioObjectID, _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) {
        var address = AudioObjectPropertyAddress(
            mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
        if AudioObjectAddPropertyListenerBlock(object, &address, queue, listener) == noErr {
            installed.append((object, address))
        } else {
            nextCheck = 0
            Diagnostics.shared.record(.routeWatchUnavailable)
        }
    }

    /// A driver may reject one or more subscriptions. Use the existing
    /// packet stream as the clock only in that case. A silent microphone
    /// still produces packets. A driver that stops is covered by InputHealth.
    func valid(_ unit: HALInput, atStop: Bool = false) -> Bool {
        // A device-change notification can still be in flight at Stop, even
        // after every subscription succeeded. Verify the sealed take against
        // its original pin/default rule on the capture queue. The unit may
        // already have stopped, so its running bit is not evidence here.
        if atStop { return InputDevice.matches(unit.sealedDevice, expected: route) }
        guard let nextCheck else { return true }
        let now = DispatchTime.now().uptimeNanoseconds
        guard now >= nextCheck else { return true }
        self.nextCheck = now &+ 500_000_000
        return unit.healthy && InputDevice.matches(unit.device, expected: route)
    }

    deinit {
        for (object, property) in installed {
            var address = property
            AudioObjectRemovePropertyListenerBlock(object, &address, queue, listener)
        }
    }
}
