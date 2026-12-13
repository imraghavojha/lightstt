import Foundation

extension Journey {
    func record(_ take: Take) async {
        let old = devices.current
        let previous = lifecycle.generation
        let startCount = started
        let openCount = opened
        let drainsBefore = drains
        failure = nil
        expiration = nil
        receipt = nil
        plan = take
        devices.take = take
        devices.attempts = 0
        devices.current = nil
        engines.take = take
        clipboard.take = take
        permission = { [weak self] in
            if take.fault == .permissionTimeout { self?.advance(31) }
            if take.fault == .cancelOpening { self?.router.handle(.cancel) }
        }
        router.handle(take.start)
        Check.require(lifecycle.stage == .starting && started == startCount + 1, "restart failed")
        Check.require(
            !lifecycle.opened(previous) && !lifecycle.claimDelivery(for: previous), "stale result")
        if take.overlap {
            router.handle(take.trigger == .mouse ? .pushDown : .mouseDown)
            router.handle(take.trigger == .mouse ? .pushUp : .mouseUp)
            Check.require(
                lifecycle.stage == .starting && started == startCount + 1, "overlap cancelled owner"
            )
        }
        if [.permissionTimeout, .cancelOpening, .denied].contains(take.fault) {
            await Check.until("permission did not resolve") { lifecycle.stage != .starting }
            Check.require(devices.attempts == 0 && opened == openCount, "opened despite denial")
            Check.require(
                (failure == .denied) == (take.fault == .denied), "missing permission failure")
            Check.require(
                (expiration == .opening) == (take.fault == .permissionTimeout),
                "missing open timeout")
            return
        }
        let retries = take.fault == .wrongRoute ? 2 : take.settling
        for i in 0..<retries {
            let delay = i == 0 ? 0.12 : 0.35
            let due = clock.monotonicTime + delay
            await Check.until("no retry") {
                devices.attempts == i + 1
                    && clock.jobs.contains { !$0.ticket.cancelled && $0.deadline == due }
            }
            Check.require(
                devices.current?.finishes == 1 && input.route == nil, "failed input was retained")
            advance(delay)
        }
        await Check.until("opening stuck") { lifecycle.stage != .starting }
        if take.fault == .wrongRoute {
            Check.require(
                failure == .unavailable && opened == openCount && devices.attempts == 3,
                "wrong microphone accepted")
            return
        }
        Check.require(
            input.route?.device == take.id && opened == openCount + 1 && input.signal == .waiting,
            "route is not sample arrival")
        let port = devices.current!
        old?.replay()
        engines.lateCrash?()
        Check.require(drainsBefore == drains, "stale take completed")
        if take.overlap {
            router.handle(.pushDown)
            if take.trigger != .pushToTalk { router.handle(.pushUp) }
            if take.trigger == .mouse { router.handle(.mouseDown) }
            Check.require(lifecycle.stage == .recording, "shortcut stole recording")
        }
        advance(take.duration)
        if take.fault == .stalled {
            port.sample?(.nan)
            await Task.yield()
            advance(2.05)
            Check.require(failure == .stalled, "no-input hang")
            port.deliver()
            return
        }
        port.sample?(0)
        await Check.until("missing silence") { input.signal == .silent }
        if take.fault != .silent {
            port.sample?(0.25)
            await Check.until("missing signal") { input.signal == .receiving }
        }
        switch take.fault {
        case .cancelRecording:
            router.handle(.cancel)
            Check.require(port.finishes == 1, "live input leaked")
            return
        case .disconnected:
            port.disconnect?()
            await Check.until("disconnect hang") { failure == .disconnected }
            port.deliver()
            return
        default: break
        }
        router.handle(take.end)
        Check.require(
            lifecycle.deadline == .draining && port.sealed && port.finishes == 1, "input not sealed"
        )
        if take.fault == .noDrain { advance(3.1) }
        if take.fault == .cancelDrain { router.handle(.cancel) }
        port.deliver()
        port.deliver()
        if [.noDrain, .cancelDrain].contains(take.fault) {
            Check.require(drains == drainsBefore, "cancelled drain accepted")
            Check.require(
                (expiration == .draining) == (take.fault == .noDrain), "missing drain timeout")
            return
        }
        Check.require(drains == drainsBefore + 1, "missing or duplicate driver completion")
        if take.fault == .silent { return }
        guard let stopped else {
            Check.require(false, "failed to process")
            return
        }
        await process(stopped)
    }

    func run(_ take: Take) async {
        let priorHistory = history.count
        let priorCopies = clipboard.items.count
        let priorRecovery = recovery
        steps += 1
        await record(take)
        let deliveredText = [Fault.success, .writeFailed, .newerClipboard].contains(take.fault)
        let failedHelper = [Fault.lateHelper, .brokenHelper].contains(take.fault)
        let cancelled = [
            Fault.cancelOpening, .cancelRecording, .cancelDrain, .cancelLoading, .cancelInference,
            .cancelFocus,
        ].contains(take.fault)
        let saved = deliveredText || failedHelper
        let copied = take.fault == .success
        Check.require(
            lifecycle.stage == (deliveredText ? .done : cancelled ? .idle : .error), "end state")
        Check.require(
            (expiration == .transcribing) == (take.fault == .lateHelper),
            "helper watchdog did not fire")
        Check.require(input.route == nil && playback == nil && stopped == nil, "owner leaked")
        Check.require(history.count == priorHistory + (saved ? 1 : 0), "lost or duplicate history")
        Check.require(
            recovery == priorRecovery + (take.fault == .disconnected ? 1 : 0), "interrupted audio")
        Check.require(
            clipboard.items.count == priorCopies + (copied ? 1 : 0), "bad clipboard side effect")
        Check.require((receipt?.submitted == true) == copied, "publication accounting")
        if saved {
            let item = history.last!
            let evidence: [UInt16?] = [nil, 10, 100, 1000]
            Check.require(
                item.0.inputGapMinimumMS == evidence[take.lengthTicks % 4],
                "lost capture timing evidence")
            Check.require(
                item.0.modelName == take.configuration.modelID && item.1 == take.audio,
                "wrong archive owner")
            Check.require(
                item.0.text.utf8.elementsEqual((failedHelper ? "" : take.phrase).utf8),
                "history altered")
        }
        if copied {
            Check.require(
                clipboard.items.last?.utf8.elementsEqual(take.phrase.utf8) == true, "lost delivery")
            if take.pluggedIn {
                await Check.until("deferred model was lost") {
                    service.snapshot.loaded == take.next
                }
            }
        }
        if take.overlap {
            advance(4.1)
            Check.require(lifecycle.stage == .idle, "undismissed popup state")
        }
    }
}

@main
enum Journeys {
    @MainActor static func main() async {
        await verifyCaptureHandoffs()
        let args = CommandLine.arguments
        var seeds = 1...100000
        if args.count != 1 {
            precondition(args.count == 3)
            let value = Int(args[2])!
            precondition(seeds.contains(value))
            if args[1] == "--seed" {
                seeds = value...value
            } else {
                precondition(args[1] == "--count")
                seeds = 1...value
            }
        }
        var plans = Set<[Take]>()
        var counts = [Int](repeating: 0, count: Fault.allCases.count)
        var helpers = 0
        var stops = 0
        var inputs = 0
        var advances = 0
        var deliveries = 0
        var recoveries = 0
        var history = 0
        var inference = 0
        for seed in seeds {
            Check.seed = seed
            var gen = Plan(seed: seed)
            let plan = gen.draws()
            Check.require(plans.insert(plan).inserted, "duplicate plan")
            weak var retired: Journey?
            do {
                let rig = Journey()
                retired = rig
                for (i, take) in plan.enumerated() {
                    Check.step = i + 1
                    counts[take.fault.rawValue] += 1
                    await rig.run(take)
                }
                rig.advance(400)
                Check.require(
                    rig.lifecycle.stage == .idle && rig.clipboard.items.count == 1,
                    "unrecovered journey")
                if !rig.plan.pluggedIn {
                    Check.require(
                        rig.service.snapshot.loaded == nil && rig.service.snapshot.warming == nil,
                        "helper survived expiry")
                }
                rig.service.shutdown()
                rig.advance(400)
                Check.require(
                    rig.clock.jobs.isEmpty && rig.engines.loads == rig.engines.exits,
                    "orphaned model")
                helpers += rig.engines.loads
                stops += rig.drains
                inputs += rig.devices.total
                advances += rig.advances
                deliveries += rig.delivered
                history += rig.history.count
                recoveries += rig.recovery
                inference += rig.engines.inferences
            }
            Check.require(retired == nil, "retained owner")
            if seed % 10000 == 0 {
                print("Journey checkpoint", seed)
                fflush(stdout)
            }
        }
        if seeds.count == 100000 { Check.require(counts.allSatisfy { $0 > 10000 }, "coverage") }
        print(
            "PASS", plans.count, "unique compound simulations", counts.reduce(0, +), "takes", counts
        )
        print(
            "Verified", inputs, "input attempts", stops, "drains", advances, "clock changes",
            helpers, "helper lifetimes")
        print(
            "Checked", inference, "requests", deliveries, "delivery outcomes", history,
            "archive entries", recoveries, "interrupted takes")
    }
}
