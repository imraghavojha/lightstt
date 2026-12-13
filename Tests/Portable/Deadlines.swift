import Foundation

@MainActor
func checkDeadlines() {
    let clock = TestClock()
    var delivered: [RecordingLifecycle.Deadline] = []
    var phases = [RecordingPhase]()
    let take = RecordingLifecycle(clock: clock, changed: { phases.append($0) }) {
        delivered.append($0)
    }
    let id = take.begin()!
    precondition(take.begin() == nil)
    let stale = clock.jobs[0].fire
    precondition(take.opened(id))
    precondition(!take.opened(id))
    stale()
    precondition(delivered.isEmpty, "retired opening timer fired")
    clock.advance(31, includeCancelled: true)
    precondition(delivered.isEmpty && take.stage == .recording)
    precondition(take.drain(id) && !take.claimDelivery(for: id))
    let capture = clock.jobs[0].fire
    precondition(take.transcribe(id) && !take.transcribe(id))
    clock.advance(1)
    precondition(take.modelStage(.loading, for: id))
    clock.advance(300, includeCancelled: true)
    precondition(take.modelStage(.processing, for: id))
    capture()
    precondition(delivered.isEmpty, "stale drain fired during inference")
    clock.advance(29)
    precondition(delivered == [.transcribing], "model preparation extended deadline")
    take.invalidate(failed: true)
    let error = clock.jobs.last!.fire
    clock.advance(3)
    take.invalidate()
    let next = take.begin()!
    precondition(next != id && !take.opened(id))
    error()
    precondition(take.opened(next))
    precondition(take.drain(next, fault: .disconnected))
    precondition(
        !take.transcribe(next) && !take.claimDelivery(for: next), "interrupted take delivered")
    clock.advance(3, includeCancelled: true)
    precondition(delivered == [.transcribing, .disconnected])
    take.invalidate()
    let fresh = take.begin()!
    precondition(take.opened(fresh) && take.drain(fresh) && take.transcribe(fresh))
    precondition(
        take.claimDelivery(for: fresh) && !take.claimDelivery(for: fresh), "duplicate claim")
    precondition(take.delivered(fresh, copied: true))
    let result = clock.jobs.last!.fire
    let restart = take.begin()!
    result()
    clock.advance(29, includeCancelled: true)
    precondition(delivered.count == 2 && take.stage == .starting)
    clock.advance(1)
    precondition(delivered.last == .opening && delivered.count == 3)
    take.invalidate()
    precondition(!take.opened(restart))
    clock.advance(500, includeCancelled: true)
    precondition(delivered.count == 3 && phases.last == .idle)
    let held = take.begin()!
    precondition(take.opened(held) && take.drain(held) && take.transcribe(held))
    precondition(!take.delivering)
    // A last-second model reply gets a separate, short delivery budget.
    clock.advance(329, includeCancelled: true)
    precondition(take.claimDelivery(for: held) && take.delivering)
    precondition(!take.modelStage(.loading, for: held))
    clock.advance(7, includeCancelled: true)
    precondition(delivered.count == 3)
    clock.advance(1)
    precondition(
        delivered.last == .delivering && delivered.count == 4,
        "unbounded insertion")
    precondition(take.delivering && !take.delivered(held, copied: false))
    take.invalidate(failed: true)
    precondition(!take.delivering)
    precondition(take.begin() == nil)
    take.invalidate()
    let request = take.begin(trigger: .pushToTalk, autoPaste: false)!
    clock.advance(8)
    precondition(take.capture == nil && take.snapshot.startDate == nil)
    let original = clock.wallTime
    precondition(take.opened(request))
    precondition(take.begin(trigger: .mouse, autoPaste: true) == nil)
    for correction in [-86400.0, 7200.0] {
        clock.wallOffset = correction
        clock.advance(0.75)
        let context = take.capture!
        precondition(context.started == original && take.snapshot.startDate == original)
        precondition(context.elapsed == (correction < 0 ? 0.75 : 1.5), "wall clock changed take")
        precondition(context.trigger == .pushToTalk && !context.autoPaste)
    }
    precondition(take.drain(request) && take.capture == nil)
    take.invalidate()
    precondition(take.snapshot.startDate == nil)
    print(
        "PASS deadline replacement, load and delivery budgets, completion reuse and stale callbacks"
    )
}
