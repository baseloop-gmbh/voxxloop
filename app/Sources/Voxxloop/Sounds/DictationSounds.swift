import AppKit
import Observation

/// A short, quiet sound when a recording starts and when it stops (SPEC section 2).
@MainActor
@Observable
final class DictationSounds {
    enum Cue: Equatable {
        case start
        case stop
    }

    private static let key = "playSounds"

    var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Self.key) }
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var previous: DictationState = .idle
    @ObservationIgnored private var wasLive = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isEnabled = defaults.object(forKey: Self.key) as? Bool ?? true
    }

    /// Which cue a change calls for. The start sound waits for the microphone, so that
    /// nothing said after it is lost. Cancelling and discarding stay silent.
    nonisolated static func cue(
        from old: DictationState, live wasLive: Bool, to new: DictationState, live isLive: Bool
    ) -> Cue? {
        if isLive, !wasLive { return .start }
        if old == .recording, new == .transcribing, wasLive { return .stop }
        return nil
    }

    /// Called with every state of the controller.
    func follow(_ state: DictationState, microphoneLive: Bool) {
        defer {
            previous = state
            wasLive = microphoneLive
        }
        guard isEnabled,
            let cue = Self.cue(from: previous, live: wasLive, to: state, live: microphoneLive)
        else { return }
        let sound = NSSound(named: cue == .start ? "Tink" : "Pop")
        sound?.volume = 0.25
        sound?.play()
    }
}
