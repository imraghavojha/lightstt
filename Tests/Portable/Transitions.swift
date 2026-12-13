/// Reference transition table independent of the production switch. Exercise
/// every source, destination, stale and current token, and terminal invalidation.
func checkTransitions() {
    typealias Stage = RecordingSession.Stage
    let edges: [Stage: Set<Stage>] = [
        .starting: [.recording],
        .recording: [.processing],
        .processing: [.loading, .done],
        .loading: [.processing],
    ]
    for source in Stage.allCases {
        let original = RecordingSession.preview(source, generation: 12)
        for target in Stage.allCases {
            for token in [11, 12, 13] {
                var session = original
                let valid = token == 12 && edges[source]?.contains(target) == true
                precondition(session.advance(target, for: token) == valid, "invalid transition")
                precondition(session.stage == (valid ? target : source))
                precondition(session.generation == 12)
            }
        }
        var begun = original
        precondition((begun.begin() != nil) == (source == .idle || source == .done))
        for failed in [false, true] {
            var session = original
            session.invalidate(failed: failed)
            precondition(session.stage == (failed ? .error : .idle))
            precondition(session.generation > original.generation)
            precondition(!session.claimDelivery(for: original.generation))
            precondition(!session.advance(.done, for: session.generation))
        }
    }
    print("PASS complete recording transition table and stale generations")
}
