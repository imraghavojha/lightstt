import AppKit
import ApplicationServices

/// Restrict all reads and actions to the launched process. No prompts,
/// system-wide event injection, location-based clicking or event monitors.
final class PickerDriver {
    let app: AXUIElement
    let pid: pid_t
    var choices = [String]()
    let count = ProcessInfo.processInfo.environment["PICKER_SIGNALS"] == "1" ? 8 : 3
    private var liveStatus = "Silent samples"
    var seen = 0
    var roles = Set<String>()
    init(pid: pid_t) {
        self.pid = pid
        app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.5)
    }
    func emit(_ key: String, _ data: [Int]) {
        print("LAB picker." + key, data)
        fflush(stdout)
    }
    func require(_ condition: Bool, line: Int = #line) {
        if !condition {
            emit("error", [line, seen, roles.count])
            exit(4)
        }
    }

    func read(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        return result == .success ? value : nil
    }
    func string(_ element: AXUIElement, _ name: String) -> String {
        read(element, name) as? String ?? ""
    }
    func children(_ element: AXUIElement) -> [AXUIElement] {
        (read(element, kAXChildrenAttribute) as? [AXUIElement]) ?? []
    }
    func text(_ element: AXUIElement) -> String {
        let value = string(element, kAXValueAttribute)
        return value.isEmpty ? string(element, kAXTitleAttribute) : value
    }
    func find(_ root: AXUIElement, _ match: (AXUIElement) -> Bool) -> AXUIElement? {
        var pending = [root]
        seen = 0
        roles.removeAll()
        while let el = pending.popLast(), seen < 800 {
            seen += 1
            roles.insert(string(el, kAXRoleAttribute))
            if match(el) { return el }
            pending.append(contentsOf: children(el).reversed())
        }
        return nil
    }
    func wait(_ line: Int = #line, _ attempt: () -> AXUIElement?) -> AXUIElement {
        for _ in 0..<45 {
            if let result = attempt() { return result }
            RunLoop.current.run(until: Date().addingTimeInterval(0.035))
        }
        emit(
            "lookup",
            [
                line, seen, roles.count, roles.contains("AXWindow") ? 1 : 0,
                roles.contains("AXMenuButton") ? 1 : 0, roles.contains("AXMenu") ? 1 : 0,
                roles.contains("AXPopUpButton") ? 1 : 0,
            ])
        exit(3)
    }
    func picker() -> AXUIElement {
        wait { find(app) { string($0, kAXIdentifierAttribute) == "lighttts.microphone" } }
    }
    func press(_ target: AXUIElement) {
        var id: pid_t = 0
        require(AXUIElementGetPid(target, &id) == .success && id == pid)
        let answer = AXUIElementPerformAction(target, kAXPressAction as CFString)
        if answer != .success { emit("press", [Int(answer.rawValue)]) }
    }
    func choose(_ index: Int, _ previous: Int) {
        // Cancellation finishes in the controller before SwiftUI has necessarily
        // rendered its idle header. Require the actual visible change as well.
        _ = wait {
            guard
                self.find(app, { string($0, kAXIdentifierAttribute) == "lighttts.inputStatus" })
                    == nil
            else { return nil }
            return self.find(app) { string($0, kAXIdentifierAttribute) == "lighttts.microphone" }
        }
        let menuButton = picker()
        let prior = text(menuButton)
        emit("before", [previous, choices.firstIndex(of: prior) ?? -1])
        if !choices.isEmpty && prior != choices[previous] {
            for _ in 0..<5 {
                RunLoop.current.run(until: Date().addingTimeInterval(0.08))
                emit("lag", [previous, choices.firstIndex(of: text(picker())) ?? -1])
            }
        }
        require(!prior.isEmpty)
        require(read(menuButton, kAXEnabledAttribute) as? Bool == true)
        require(read(app, kAXFrontmostAttribute) as? Bool == true)
        press(menuButton)
        let menu = wait {
            find(menuButton) { string($0, kAXRoleAttribute) == kAXMenuRole }
                ?? find(app) {
                    string($0, kAXRoleAttribute) == kAXMenuRole && children($0).count >= 3
                }
        }
        let entries = children(menu).filter { string($0, kAXRoleAttribute) == kAXMenuItemRole }
        // SwiftUI's inline Picker inserts two native separator menu items.
        // Check both of them and every intervening entry, including enabled state.
        func enabled(_ item: AXUIElement) -> Bool? { read(item, kAXEnabledAttribute) as? Bool }
        emit(
            "structure",
            entries.map { (enabled($0).map { $0 ? 1 : 0 } ?? 2) + (text($0).isEmpty ? 4 : 0) })
        require(entries.count == count + 2)
        for item in [entries[0], entries[count + 1]] {
            require(
                text(item).isEmpty && enabled(item) == false
                    && string(item, kAXMenuItemMarkCharAttribute).isEmpty)
        }
        let items = Array(entries[1...count])
        require(items.allSatisfy { enabled($0) == true })
        let labels = items.map { text($0) }
        emit(
            "choices",
            [
                items.count, Set(labels).count, labels.filter { !$0.isEmpty }.count,
                labels.firstIndex(of: prior) ?? -1,
                items.filter { !string($0, kAXMenuItemMarkCharAttribute).isEmpty }.count,
            ])
        emit("order", labels.map { choices.firstIndex(of: $0) ?? -1 })
        require(labels.count == count && Set(labels).count == items.count)
        require(labels[0].hasPrefix("System Default") && labels[1].hasPrefix("Pin "))
        require(prior == labels[previous])
        let checked = items.indices.filter {
            !string(items[$0], kAXMenuItemMarkCharAttribute).isEmpty
        }
        require(checked == [previous])
        if choices.isEmpty { choices = labels }
        require(labels == choices)
        press(items[index])
        _ = wait {
            guard find(app, { string($0, kAXRoleAttribute) == kAXMenuRole }) == nil else {
                return nil
            }
            return find(app) { string($0, kAXIdentifierAttribute) == "lighttts.microphone" }
        }
        verify(index)
    }
    func verify(_ index: Int) {
        _ = wait {
            find(app) {
                string($0, kAXIdentifierAttribute) == "lighttts.microphone"
                    && text($0) == choices[index]
            }
        }
    }
    func signal(_ index: Int) {
        let label = wait {
            find(app) {
                string($0, kAXIdentifierAttribute) == "lighttts.inputStatus"
                    && text($0).contains(liveStatus)
            }
        }
        let name = choices[index].replacingOccurrences(of: "System Default · ", with: "")
            .replacingOccurrences(of: "Pin ", with: "")
        require(text(label).contains(name))
    }
    func run() {
        while true {
            let phase = getchar()
            if phase == 81 { return }
            require((49...51).contains(phase))
            let i = Int(getchar()) - 48
            let previous = Int(getchar()) - 48
            require((0..<count).contains(i) && (0..<count).contains(previous))
            autoreleasepool {
                if phase == 49 {
                    choose(i, previous)
                } else {
                    if phase == 50 {
                        require(previous == 0 || (previous == 1 && count == 8))
                        liveStatus = previous == 0 ? "Silent samples" : "Receiving audio"
                    }
                    verify(i)
                    signal(phase == 50 ? i : previous)
                }
                emit("result", [Int(phase) - 48, i])
            }
        }
    }
}

@main enum Operate {
    static func main() {
        let env = ProcessInfo.processInfo.environment
        precondition(
            env["GITHUB_ACTIONS"] == "true" && env["RUNNER_ENVIRONMENT"] == "github-hosted"
                && env["VIRTUAL_RUNNER"] == "yes")
        precondition(AXIsProcessTrusted())
        let driver = PickerDriver(pid: pid_t(CommandLine.arguments[1])!)
        driver.run()
    }
}
