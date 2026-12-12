import CoreAudio
import Darwin

/// Distinguish an idle audio system from unavailable playback information. A running
/// output can be silent. This probe can never establish a successful pause or resume.
enum OutputActivity {
    case idle, inUse, unavailable

    private static func value(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector)
        -> UInt32?
    {
        var address = AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var word: UInt32 = 0
        var size = UInt32(MemoryLayout.size(ofValue: word))
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &word) == noErr,
            size == MemoryLayout.size(ofValue: word)
        else { return nil }
        return word
    }

    static func snapshot() -> Self {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyProcessObjectList,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        let system = AudioObjectID(kAudioObjectSystemObject)
        var size: UInt32 = 0
        let stride = UInt32(MemoryLayout<AudioObjectID>.stride)
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr,
            size.isMultiple(of: stride), size <= stride * 8192
        else { return .unavailable }
        if size == 0 { return .idle }
        var processes = [AudioObjectID](repeating: 0, count: Int(size / stride))
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &processes) == noErr,
            size.isMultiple(of: stride), size / stride <= processes.count
        else { return .unavailable }
        for process in processes.prefix(Int(size / stride)) {
            guard let active = value(process, kAudioProcessPropertyIsRunningOutput) else {
                return .unavailable
            }
            if active != 0 && value(process, kAudioProcessPropertyPID) != UInt32(getpid()) {
                return .inUse
            }
        }
        return .idle
    }
}
