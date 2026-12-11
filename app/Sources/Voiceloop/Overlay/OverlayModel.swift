import Observation

/// What the overlay view needs: the phase to show and where to read the voice level.
@MainActor
@Observable
final class OverlayModel {
    var phase: OverlayPhase = .hidden
    @ObservationIgnored let levelMeter: AudioLevelMeter

    init(levelMeter: AudioLevelMeter) {
        self.levelMeter = levelMeter
    }
}
