import Foundation

var shortcut = ToggleShortcutState()
var cancel = CancelRegistrationState()
cancel.setInstalled(true)
for index in 0..<1000 {
    precondition(!shortcut.modifier(true))
    switch index % 3 {
    case 0: shortcut.usedInChord()
    case 1: shortcut.reset()
    default: break
    }
    precondition(shortcut.modifier(false) == (index % 3 == 2))
    precondition(!shortcut.modifier(false))
    precondition(shortcut.key(true))
    precondition(!shortcut.key(true))
    precondition(!shortcut.key(false))
    cancel.setRecording(true)
    precondition(cancel.shouldRegister)
    cancel.setRecording(false)
    precondition(!cancel.shouldRegister)
}
print("PASS 1000 simulated shortcut cycles")

let lengths = [0, 1, 319, 320, 321, 7999, 8000, 15999, 16000, 16001, 160003]
var count = 0
for length in lengths {
    for amplitude: Float in [0, 0.001, 0.05, -0.8] {
        var raw = [Float](repeating: amplitude, count: length)
        for index in raw.indices where index < length / 4 || index >= length - length / 4 {
            raw[index] = 0
        }
        for trim in [false, true] {
            for normalize in [false, true] {
                let output = AudioProcessing.apply(raw, removeSilence: trim, normalize: normalize)
                precondition(output.allSatisfy { $0.isFinite && abs($0) <= 1 })
                precondition(output.count <= length)
                if !trim { precondition(output.count == length) }
                if !trim && !normalize { precondition(output == raw) }
                if trim && abs(amplitude) <= 0.001 { precondition(output.isEmpty) }
                if abs(amplitude) >= 0.05 && length > 0 {
                    precondition(output.contains { $0 != 0 })
                }
                let wav = RecordingWAV.encode(output)
                precondition(wav.count == 44 + 4 * output.count)
                precondition(wav.prefix(4) == Data("RIFF".utf8))
                #if _endian(little)
                    precondition(output.withUnsafeBytes { wav.dropFirst(44).elementsEqual($0) })
                #endif
                count += 1
            }
        }
    }
}
print("PASS \(count) synthetic audio and WAV cases")

let builtIn = InputDevice(id: "A", name: "A")
let usb = InputDevice(id: "B", name: "B")
var inputs = InputInventory()
let old = inputs.request()
let fresh = inputs.request()
inputs.accept(fresh, devices: [builtIn, usb, usb], current: usb)
inputs.accept(old, devices: [builtIn], current: builtIn)
precondition(inputs.choices(selected: usb.id).map(\.id) == ["", "A", "B"])
precondition(inputs.choices(selected: "").first?.name == "System Default (B)")
let unplug = inputs.request()
inputs.accept(unplug, devices: [builtIn], current: builtIn)
precondition(
    inputs.choices(selected: usb.id).last == InputDevice(id: "B", name: "Unavailable microphone"))
let reconnect = inputs.request()
inputs.accept(reconnect, devices: [builtIn, usb], current: builtIn)
precondition(inputs.choices(selected: usb.id).last == usb)
print("PASS pin, follow default, stale refresh, unplug and reconnect")
