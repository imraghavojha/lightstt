public struct InputDeviceDescriptor: Equatable, Sendable, Identifiable {
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

/// A single inventory for both selectors. An empty identifier follows the
/// default. Every nonempty identifier remains a pin, including a missing pin.
/// Display names never participate in routing.
public struct InputInventory: Sendable, Equatable {
    private let options: [InputDeviceDescriptor]
    private let names: [String: String]
    public let defaultAlias: Diagnostics.Alias?

    public init(available: [InputDeviceDescriptor], systemDefault: InputDeviceDescriptor?) {
        var seen = Set<String>()
        var devices = available.filter { !$0.id.isEmpty && seen.insert($0.id).inserted }
        let current = systemDefault.flatMap { $0.id.isEmpty ? nil : $0 }
        defaultAlias = current.map { .init($0.id) }
        if let current {
            if let index = devices.firstIndex(where: { $0.id == current.id }) {
                devices[index] = current
            } else {
                devices.append(current)
            }
        }
        let byName = Dictionary(grouping: devices, by: \.name)
        var labels = [String: String]()
        var used = Set(byName.keys)
        used.insert("System Default")
        used.insert("Unavailable microphone")
        // Work in UID order so enumeration order and default changes never
        // swap two identical microphones. Skip real names such as "USB (1)".
        for key in byName.keys.sorted() {
            let group = byName[key]!.sorted { $0.id < $1.id }
            var index = 0
            for item in group {
                let name = key.isEmpty ? "Microphone" : key
                if group.count == 1 && !key.isEmpty && name != "System Default"
                    && name != "Unavailable microphone"
                {
                    labels[item.id] = name
                } else {
                    var label: String
                    repeat {
                        index += 1
                        label = "\(name) (\(index))"
                    } while !used.insert(label).inserted
                    labels[item.id] = label
                }
            }
        }
        var result = [InputDeviceDescriptor]()
        if let current, let selected = labels[current.id] {
            let follow = "System Default · " + selected
            let pin = "Pin " + selected
            used.insert(pin)
            used.insert(follow)
            result.append(.init(id: "", name: follow))
            result.append(.init(id: current.id, name: pin))
            // Reserve both routing actions before a device can impersonate them.
            for id in labels.keys.sorted() where labels[id] == follow || labels[id] == pin {
                let original = labels[id]!
                var index = 1
                while !used.insert("\(original) (\(index))").inserted { index += 1 }
                labels[id] = "\(original) (\(index))"
            }
        } else {
            result.append(.init(id: "", name: "System Default"))
        }
        for device in devices where device.id != current?.id {
            result.append(.init(id: device.id, name: labels[device.id]!))
        }
        options = result
        names = labels
    }

    public func choices(for selected: String) -> [InputDeviceDescriptor] {
        if selected.isEmpty || names[selected] != nil { return options }
        return options + [.init(id: selected, name: "Unavailable microphone")]
    }

    func label(for uid: String, fallback: String) -> String { names[uid] ?? fallback }
}

@MainActor
public protocol InputDevicesProviding: AnyObject {
    func devices() async -> [InputDeviceDescriptor]
}
