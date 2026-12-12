import Foundation
import CoreAudio

@main
enum OutputWatch {
    static func main() {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        let device = read(
            AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyDefaultOutputDevice)
        precondition(device != 0)
        while getchar() == 83 {
            let a = OutputActivity.snapshot()
            let b = read(device, kAudioDevicePropertyDeviceIsRunningSomewhere)
            let c = read(device, kAudioDevicePropertyDeviceIsRunning)
            print("OBS", a == .idle ? 0 : a == .inUse ? 1 : 2, b, c)
            fflush(stdout)
        }
    }
    private static func read(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector) -> UInt32
    {
        var address = AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 4
        var value: UInt32 = 0
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr, size == 4
        else { return 2 }
        return value
    }
}
