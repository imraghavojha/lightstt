import Foundation

extension Diagnostics {
    public func changed(_ phase: RecordingPhase) {
        switch phase {
        case .starting:
            record(.start)
            trace(.phaseStarting)
        case .recording: trace(.phaseRecording)
        case .processing(.loadingModel): trace(.phaseLoading)
        case .processing(.transcribing): trace(.phaseProcessing)
        case .processing(.savingHistory): trace(.phaseSaving)
        case .done: trace(.phaseDone)
        case .idle: trace(.phaseIdle)
        case .error: trace(.phaseError)
        }
    }

    /// Extra observations for the optional local journal. The 128-entry
    /// snapshot and its replay format do not depend on tracing being enabled.
    public enum Step: String, Codable, Sendable, CaseIterable {
        case launch, traceEnabled, traceStopped, shutdown, sleep, wake, previousExitUnknown
        case processSample, lostEvents, writeFailed, recoveredTail
        case permissionQuery, microphoneGranted, microphoneDenied, microphoneRestricted
        case microphoneUndecided, accessibilityGranted, accessibilityMissing
        case hotkeyInstalled, hotkeyUnavailable, shortcutsSuspended, shortcutsReconfigured
        case phaseIdle, phaseStarting, phaseRecording, phaseLoading, phaseProcessing, phaseSaving
        case phaseDone, phaseError, startRejected, fromMouse, fromPush, fromToggle
        case configuration, modelChoice, modelPolicy, claimedDefault, inputChoice
        case recordingOptions, playbackOptions, deliveryOptions, shortcutOptions, libraryOptions
        case modelCatalogReady, modelSelected, modelClaimed, modelMissing, modelLoadStarted
        case modelLoadFinished, onBattery, onAC, modelIdleDeadline, modelUnloadRequested
        case permissionGranted, requestedRoute, selectedRoute, actualRoute, routeMissing
        case routeNotice, routeMatches, routeMismatch, sealVerified, sealRejected, defaultChanged
        case captureOpened, captureSealed, drainedFrames, openingAbandoned, captureInterrupted
        case preprocessingStarted, preprocessingFinished, processedFrames, silenceRemoved
        case helperSpawned, helperLaunchFailed, helperStopping, helperExited, helperExitUnexpected
        case helperSignal, helperKillRequested, helperWaitFailed, helperRequest, helperResponse
        case helperRequestFailed, helperProtocolError, helperTimedOut, helperCancelled,
            helperPCMWrite, helperPCMWritten
        case helperReadUS, helperInferenceUS, helperWarmUS, helperTimingMissing
        case focusLookup, focusAcquired, focusMissing, focusChanged, focusVerified
        case clipboardSnapshot, clipboardPrepared, clipboardRestoreRequested, clipboardRestoreFailed
        case clipboardSkipped, postedCopy, postedPaste, deliveryFailed
        case popupRequested, popupVisible, popupNotVisible, popupRepositioned
        case historyLoading, historyLoaded, historyQueued, historyRetry, historyFallback
        case historyBacklog, historyDeleted, historyExpired, historyMove, historyMoved
        case historyMoveFailed, historyFlush, historyFlushed, historyDiscarded, reprocessRequested
        case quitAborted, quitApproved, samplesArrived, captureOpenRequested, routeRecovered
        case downloadRequested, downloadFinished, downloadFailed, downloadCancelled, modelRemoved
        case pauseOwnershipAcquired, pauseOwnershipReleased, pauseOwnershipRevoked
        case volumeOwnershipAcquired, volumeOwnershipReleased, volumeOwnershipRevoked
    }

    /// Fixed numeric measurements only. No emitter can send a string,
    /// exception, file name, keyboard code, pointer, PCM or transcript.
    public enum Value: Sendable {
        case frames(Int)
        case durationUS(UInt64)
        case flags(UInt16)
        case count(Int)
        case signal(Int32)

        var number: UInt32 {
            switch self {
            case .frames(let n), .count(let n): return UInt32(clamping: n)
            case .durationUS(let time): return UInt32(clamping: time)
            case .flags(let bits): return UInt32(bits)
            case .signal(let sig): return UInt32(clamping: sig)
            }
        }
    }

    /// An in-memory equivalence key. Hasher is randomized each launch. Neither
    /// the key nor the original identifier can be sent to the receiver.
    public struct Alias: Hashable, Sendable {
        private let digest: Int
        public init<T: Hashable>(_ identity: T) { digest = identity.hashValue }
    }

    public struct Observation: Sendable {
        public let event: Event?
        public let step: Step?
        public let take: UInt64
        public let value: UInt32?
        public let time: UInt64

        init(event: Event? = nil, step: Step? = nil, take: UInt64, value: UInt32? = nil) {
            self.event = event
            self.step = step
            self.take = take
            self.value = value
            time = DispatchTime.now().uptimeNanoseconds
        }
    }

    /// Called in event order under the snapshot lock. Implementations may
    /// only enqueue. No file operations, UI calls or calls back into the log.
    public protocol Receiver: AnyObject, Sendable {
        func enqueue(_ observation: Observation)
    }
}
