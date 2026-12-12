// Read only our disposable input driver's aggregate counters. The driver
// exports neither sample values nor any identities.
import CoreAudio
import Foundation

let uid = "org.lighttts.ci.signal.5" as CFString
var address = AudioObjectPropertyAddress(
    mSelector: kAudioHardwarePropertyTranslateUIDToDevice,
    mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
var device: AudioObjectID = 0
var size: UInt32 = 4
let lookup = withUnsafePointer(to: uid) {
    AudioObjectGetPropertyData(
        AudioObjectID(kAudioObjectSystemObject), &address,
        UInt32(MemoryLayout<CFString>.size), $0, &size, &device)
}
guard lookup == noErr, device != 0 else { exit(2) }
address.mSelector = 0x6c74_6672
var value = "" as CFString
size = UInt32(MemoryLayout<CFString>.size)
let status = withUnsafeMutablePointer(to: &value) {
    AudioObjectGetPropertyData(device, &address, 0, nil, &size, $0)
}
guard status == noErr else { exit(3) }
let fields = (value as String).split(separator: " ")
let result = fields.compactMap { Int($0) }
guard fields.count == 5, result.count == 5 else { exit(4) }
print(result)
