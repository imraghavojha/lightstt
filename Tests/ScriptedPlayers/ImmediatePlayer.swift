/// A direct test double has no discovery step. Tests of the address race
/// can override command(_:for:) and retire the take before returning it.
protocol ImmediatePlayer: PlayerControlling {
    func pause(_ player: String) -> Bool
    func resume(_ player: String) -> Bool
}

extension ImmediatePlayer {
    func command(_ action: PlayerCommand, for player: String) -> () -> Bool {
        { action == .pause ? pause(player) : resume(player) }
    }
}
