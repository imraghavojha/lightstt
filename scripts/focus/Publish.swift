import AppKit
import ApplicationServices
import LightTTSRuntime

@main @MainActor enum Publish {
    static func reply(_ status: String, _ tick: UInt64) {
        print(status, tick)
        fflush(stdout)
    }

    static func require(_ ok: Bool, _ line: UInt64 = #line) {
        if !ok {
            reply("fault", line)
            exit(2)
        }
    }

    static func main() {
        let env = ProcessInfo.processInfo.environment
        require(env["RUNNER_ENVIRONMENT"] == "github-hosted" && env["GITHUB_ACTIONS"] == "true")
        let receiver = pid_t(CommandLine.arguments[1])!
        require(
            NSRunningApplication(processIdentifier: receiver)?.bundleIdentifier
                == "test.lighttts.receipts")
        require(AXIsProcessTrusted() && CGPreflightPostEventAccess())
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        var arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        arguments["restoreClipboard"] = true
        arguments["sendOnShift"] = false
        UserDefaults.standard.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
        let service = makeNativeInsertionService()
        DispatchQueue.main.async {
            FileHandle.standardInput.readabilityHandler = { handle in
                let bytes = handle.availableData
                guard bytes.count == 1 else { exit(3) }
                Task { @MainActor in
                    if bytes[0] == 81 { exit(0) }
                    require(bytes[0] == 80)
                    let content = try! String(contentsOfFile: "expected.bin", encoding: .utf8)
                    func valid() -> Bool {
                        NSWorkspace.shared.frontmostApplication?.processIdentifier == receiver
                    }
                    require(valid())
                    let start = mach_absolute_time()
                    let captured = service.captureAtStop()
                    let target = await captured.result()
                    let focus = mach_absolute_time()
                    require(target.disposition == .editable)
                    var posted: UInt64 = 0
                    captured.receipt.onSubmit = { posted = mach_absolute_time() }
                    let outcome = await service.deliver(
                        content, to: captured, autoPaste: true, isCurrent: valid)
                    require(outcome.delivery == .posted && posted != 0)
                    let confirmed = await captured.receipt.observedPaste()
                    let confirmedTime = mach_absolute_time()
                    require(confirmed && valid())
                    await ClipboardSession.shared.finish()
                    reply("start", start)
                    reply("focus", focus)
                    reply("post", posted)
                    reply("observed", confirmedTime)
                }
            }
            reply("online", UInt64(getpid()))
        }
        app.run()
    }
}
