import CoreAudio
import Foundation

func device(_ index: Int) -> AudioObjectID? {
    let uid = "org.lighttts.ci.signal." + String(index) as CFString
    var address = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyTranslateUIDToDevice,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain)
    var translated: AudioObjectID = 0
    var size: UInt32 = 4
    let status = withUnsafePointer(to: uid) {
        AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &address, UInt32(MemoryLayout<CFString>.size),
            $0, &size, &translated)
    }
    return status == 0 && translated != 0 ? translated : nil
}

func streamCount(_ device: AudioObjectID, input: Bool) -> Int {
    var address = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyStreams,
        mScope: input ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput,
        mElement: kAudioObjectPropertyElementMain)
    var bytes: UInt32 = 0
    precondition(AudioObjectGetPropertyDataSize(device, &address, 0, nil, &bytes) == 0)
    return Int(bytes) / MemoryLayout<AudioStreamID>.size
}

let expected = CommandLine.arguments.last == "speech" ? 6 : 5
let total = Set((0..<expected).compactMap(device))
for fixture in total {
    precondition(streamCount(fixture, input: true) == 1 && streamCount(fixture, input: false) == 0)
}
if total.count != expected { exit(3) }
print("PASS", expected, "distinct input-only fixture devices registered with HAL")
