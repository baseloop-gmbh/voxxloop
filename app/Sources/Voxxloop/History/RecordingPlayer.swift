import AVFoundation
import Observation

/// Plays one kept recording at a time.
@MainActor
@Observable
final class RecordingPlayer: NSObject {
    private(set) var playing: UUID?

    @ObservationIgnored private var player: AVAudioPlayer?

    func toggle(_ id: UUID, file: RecordingFile) {
        let wasPlaying = playing == id
        stop()
        guard !wasPlaying else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: file.url)
            player.delegate = self
            guard player.play() else { return }
            self.player = player
            playing = id
        } catch {
            Log.audio.error("Could not play a recording: \(error.localizedDescription, privacy: .public)")
        }
    }

    func stop() {
        // Read by the app while it follows the dictation, so nothing changes without need.
        guard player != nil else { return }
        player?.stop()
        player = nil
        playing = nil
    }
}

extension RecordingPlayer: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let finished = ObjectIdentifier(player)
        Task { @MainActor in
            // Another recording may have been started meanwhile.
            guard let current = self.player, ObjectIdentifier(current) == finished else { return }
            stop()
        }
    }
}
