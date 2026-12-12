import Foundation

/// One owner of session identity. Only the recording that requested an asynchronous
/// operation may consume its result, and only one delivery can be claimed per stop.
public struct RecordingSession {
    public enum Stage: String, Codable, Sendable, CaseIterable {
        case idle, starting, recording, processing, loading, done, error
    }
    public private(set) var stage = Stage.idle
    public private(set) var generation = 0
    private(set) var claimed = false

    public init() {}

    public var phase: RecordingPhase {
        switch stage {
        case .idle: return .idle
        case .starting: return .starting
        case .recording: return .recording
        case .loading: return .processing(.loadingModel)
        case .processing: return .processing(.transcribing)
        case .done: return .done
        case .error: return .error(SessionFailure(category: .other, message: ""))
        }
    }

    public var snapshot: RecordingSnapshot {
        RecordingSnapshot(
            phase: phase,
            sessionID: stage == .idle ? nil : SessionID(generation: UInt64(generation)),
            startDate: nil, message: nil)
    }

    public mutating func begin() -> Int? {
        guard stage == .idle || stage == .done else { return nil }
        generation += 1
        claimed = false
        stage = .starting
        return generation
    }

    @discardableResult
    public mutating func advance(_ next: Stage, for token: Int) -> Bool {
        guard generation == token else { return false }
        switch (stage, next) {
        case (.starting, .recording), (.recording, .processing),
            (.processing, .loading), (.loading, .processing), (.processing, .done):
            stage = next
            return true
        default: return false
        }
    }

    public mutating func claimDelivery(for token: Int) -> Bool {
        guard generation == token, stage == .processing, !claimed else { return false }
        claimed = true
        return true
    }

    public mutating func invalidate(failed: Bool = false) {
        generation += 1
        stage = failed ? .error : .idle
    }

    public static func preview(_ stage: Stage, generation: Int) -> Self {
        var result = Self()
        result.stage = stage
        result.generation = generation
        return result
    }
}
