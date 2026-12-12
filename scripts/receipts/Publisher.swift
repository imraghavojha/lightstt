import AppKit
import ApplicationServices
import Foundation
import LightTTSRuntime

@main @MainActor
enum Publisher {
    static func signal(_ label: String, _ value: UInt64) {
        print(label, value)
        fflush(stdout)
    }
    static func exercise(_ target: pid_t) async {
        func verify() -> Bool {
            NSWorkspace.shared.frontmostApplication?.processIdentifier == target
                && NSRunningApplication(processIdentifier: target)?.bundleIdentifier
                    == "test.lighttts.receipts"
        }
        precondition(AXIsProcessTrusted() && CGPreflightPostEventAccess() && verify())
        let text = try! String(contentsOfFile: "expected.bin", encoding: .utf8)
        precondition(!text.isEmpty)
        let service = makeNativeInsertionService()
        let start = mach_absolute_time()
        let ticket = service.captureAtStop()
        let focus = await ticket.result()
        precondition(focus.disposition == .editable && verify())
        let prepared = mach_absolute_time()
        var posted: UInt64 = 0
        ticket.receipt.onSubmit = { posted = mach_absolute_time() }
        let result = await service.deliver(text, to: ticket, autoPaste: true, isCurrent: verify)
        precondition(result.delivery == .posted && posted > 0 && ticket.receipt.submitted)
        let observed = await ticket.receipt.observedPaste()
        let acknowledged = mach_absolute_time()
        await ClipboardSession.shared.finish()
        precondition(verify())
        signal("began", start)
        signal("prepared", prepared)
        signal("published", posted)
        signal("confirmed", acknowledged)
        signal("observed", observed ? 1 : 0)
    }

    static func main() {
        let env = ProcessInfo.processInfo.environment
        precondition(env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["VIRTUAL_RUNNER"] == "yes")
        let target = pid_t(CommandLine.arguments[1])!
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        DispatchQueue.main.async {
            FileHandle.standardInput.readabilityHandler = { input in
                let data = input.availableData
                precondition(data.count == 1)
                if data[0] == 81 { exit(0) }
                precondition(data[0] == 80)
                Task { @MainActor in await exercise(target) }
            }
            signal("online", UInt64(getpid()))
        }
        app.run()
    }
}
