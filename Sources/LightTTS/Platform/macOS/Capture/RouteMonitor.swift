import Foundation
import CoreAudio
import LightTTSRuntime
import LightTTSHAL

/// Event-driven readback, held only by an active capture. A callback is a reason to
/// re-check the Audio Unit. It does not prove that a particular route changed.
final class RouteMonitor {
    private let queue: DispatchQueue
    private let listener: AudioObjectPropertyListenerBlock
    private let route: RouteIdentity
    private let attempt: Diagnostics.Attempt
    private var nextCheck: UInt64?

    private var installed: [LTHALObservation] = []

    init(
        route: RouteIdentity, queue: DispatchQueue,
        attempt: Diagnostics.Attempt = Diagnostics.shared.context(),
        changed: @escaping @Sendable () -> Void
    ) {
        self.queue = queue
        self.route = route
        self.attempt = attempt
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
        let address = AudioObjectPropertyAddress(
            mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
        if let observation = LTHALObservation(
            object: object, property: address, queue: queue, handler: listener)
        {
            installed.append(observation)
        } else {
            nextCheck = 0
            Diagnostics.shared.record(.routeWatchUnavailable, attempt: attempt)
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
        if atStop {
            let valid = InputDevice.matches(unit.sealedDevice, expected: route, attempt: attempt)
            Diagnostics.shared.trace(valid ? .sealVerified : .sealRejected, attempt: attempt)
            return valid
        }
        guard let nextCheck else { return true }
        let now = DispatchTime.now().uptimeNanoseconds
        guard now >= nextCheck else { return true }
        self.nextCheck = now &+ 500_000_000
        return unit.healthy && InputDevice.matches(unit.device, expected: route, attempt: attempt)
    }
}
