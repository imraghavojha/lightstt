import Foundation
import CoreAudio
import LightTTSRuntime

/// Event-driven readback, held only by an active capture. A callback is a reason to
/// re-check the Audio Unit. It does not prove that a particular route changed.
final class RouteMonitor {
    private let queue: DispatchQueue
    private let listener: AudioObjectPropertyListenerBlock
    private var installed: [(AudioObjectID, AudioObjectPropertyAddress)] = []

    init(
        route: RouteIdentity, queue: DispatchQueue,
        changed: @escaping @Sendable () -> Void
    ) {
        self.queue = queue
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
            Diagnostics.shared.record(.routeWatchUnavailable)
        }
    }

    deinit {
        for (object, property) in installed {
            var address = property
            AudioObjectRemovePropertyListenerBlock(object, &address, queue, listener)
        }
    }
}
