import Observation

/// What the overlay view needs: the phase to show, the label above the glow and where
/// to read the voice level.
@MainActor
@Observable
final class OverlayModel {
    var phase: OverlayPhase = .hidden
    var label: String?
    @ObservationIgnored let levelMeter: AudioLevelMeter

    init(levelMeter: AudioLevelMeter) {
        self.levelMeter = levelMeter
    }
}
