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

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isEnabled = defaults.object(forKey: Self.key) as? Bool ?? true
    }

    /// Which cue a change of state calls for. Cancelling and discarding stay silent.
    nonisolated static func cue(from old: DictationState, to new: DictationState) -> Cue? {
        switch (old, new) {
        case (.recording, .recording): nil
        case (_, .recording): .start
        case (.recording, .transcribing): .stop
        default: nil
        }
    }

    /// Called with every state of the controller.
    func follow(_ state: DictationState) {
        defer { previous = state }
        guard isEnabled, let cue = Self.cue(from: previous, to: state) else { return }
        let sound = NSSound(named: cue == .start ? "Tink" : "Pop")
        sound?.volume = 0.25
        sound?.play()
    }
}
