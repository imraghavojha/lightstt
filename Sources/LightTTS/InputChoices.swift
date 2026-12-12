struct InputDevice: Identifiable, Equatable, Sendable {
    let id: String
    let name: String

    /// Only the empty ID follows system changes. A pin survives disconnection.
    static func choices(
        available: [InputDevice], systemDefault: InputDevice?, selected: String = ""
    ) -> [InputDevice] {
        let label = systemDefault.map { "System Default (\($0.name))" } ?? "System Default"
        var choices = [InputDevice(id: "", name: label)]
        var seen: Set<String> = [""]
        for device in available where seen.insert(device.id).inserted {
            choices.append(device)
        }
        if !seen.contains(selected) {
            choices.append(InputDevice(id: selected, name: "Unavailable microphone"))
        }
        return choices
    }
}

struct InputInventory {
    private var revision = 0
    private var available: [InputDevice] = []
    private var systemDefault: InputDevice?

    mutating func request() -> Int {
        revision += 1
        return revision
    }

    mutating func accept(_ token: Int, devices: [InputDevice], current: InputDevice?) {
        guard token == revision else { return }
        available = devices
        systemDefault = current
    }

    func choices(selected: String) -> [InputDevice] {
        InputDevice.choices(available: available, systemDefault: systemDefault, selected: selected)
    }
}
