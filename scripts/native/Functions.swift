import AppKit
import Carbon.HIToolbox

final class Quiet: NSWindow {
    override func keyDown(with event: NSEvent) {}
    override func keyUp(with event: NSEvent) {}
}

@main @MainActor enum Keys {
    static var pressed: [UInt32:Int] = [:]
    static var released: [UInt32:Int] = [:]
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        DispatchQueue.main.async {
            Task { @MainActor in await probe() }
        }
        app.run()
    }
    static func probe() async {
        precondition(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted")
        precondition(AXIsProcessTrusted() && CGPreflightPostEventAccess())
        let w = Quiet(contentRect:NSRect(x:0,y:0,width:320,height:240),styleMask:.titled,backing:.buffered,defer:false)
        w.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
        try! await Task.sleep(nanoseconds:350_000_000)
        var types = [EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)), EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased))]
        var handler: EventHandlerRef?
        let installed=InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            guard let event else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            guard GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr else { return OSStatus(eventNotHandledErr) }
            MainActor.assumeIsolated {
                if GetEventKind(event) == UInt32(kEventHotKeyPressed) { Keys.pressed[id.id, default:0] += 1 }
                else { Keys.released[id.id, default:0] += 1 }
            }
            return noErr
        }, types.count, &types, nil, &handler)
        precondition(installed == 0)
        var count = 0
        let exclusive = CommandLine.arguments.contains("--exclusive")
        for mode in [exclusive] {
            for code in [79,64,106,80,49,0] {
                for mods: CGEventFlags in [[],.maskAlternate, .maskSecondaryFn] {
                    var ref: EventHotKeyRef?
                    let id = UInt32(code+1)
                    let flags = mods.contains(.maskAlternate) ? UInt32(optionKey) : 0
                    let status = RegisterEventHotKey(UInt32(code),flags, EventHotKeyID(signature:0x4c545453,id:id),
                        GetApplicationEventTarget(), mode ? UInt32(kEventHotKeyExclusive) : 0, &ref)
                    let before = [pressed[id, default:0], released[id,default:0]]
                    if status == 0 {
                        try! await Task.sleep(nanoseconds:50_000_000)
                        for down in [true,false] {
                            if !NSApp.isActive || !w.isKeyWindow {
                                NSApp.activate(ignoringOtherApps:true)
                                w.makeKeyAndOrderFront(nil)
                                try! await Task.sleep(nanoseconds:200_000_000)
                            }
                            if !NSApp.isActive || !w.isKeyWindow {
                                print("LAB keys.focus", [count,down ? 1:0,NSApp.isActive ? 1:0,w.isKeyWindow ? 1:0])
                                exit(2)
                            }
                            let e=CGEvent(keyboardEventSource:CGEventSource(stateID:.hidSystemState), virtualKey:CGKeyCode(code),keyDown:down)!
                            e.flags=mods
                            e.post(tap:.cghidEventTap)
                            try! await Task.sleep(nanoseconds:55_000_000)
                        }
                        UnregisterEventHotKey(ref!)
                    }
                    count += 1
                    print("LAB keys.probe",[mode ? 1:0,code,mods.isEmpty ? 0 : (mods.contains(.maskSecondaryFn) ? 1 : 2),Int(status),pressed[id,default:0]-before[0],released[id,default:0]-before[1]])
                    fflush(stdout)
                }
            }
        }
        precondition(count == 18)
        exit(0)
    }
}
