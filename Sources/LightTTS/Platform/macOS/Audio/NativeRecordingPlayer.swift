import AVFoundation
import LightTTSRuntime

@MainActor
final class NativeRecordingPlayer: NSObject, RecordingPlayer, AVAudioPlayerDelegate {
    private let player: AVAudioPlayer
    var onFinish: ((Bool) -> Void)?
    var isPlaying: Bool { player.isPlaying }

    init(url: URL) throws {
        player = try AVAudioPlayer(contentsOf: url)
        super.init()
        player.delegate = self
    }

    func play(from start: TimeInterval) -> Bool {
        guard start < player.duration else { return false }
        player.currentTime = start
        return player.play()
    }

    func stop() {
        player.delegate = nil
        player.stop()
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in self?.onFinish?(flag) }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        Task { @MainActor [weak self] in self?.onFinish?(false) }
    }
}
