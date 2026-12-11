import Foundation
import Observation

/// Drives the menu bar loop's pulse while a dictation runs: it follows the voice while
/// recording and breathes slowly while transcribing. Stops completely when idle.
@MainActor
@Observable
final class MenuBarPulse {
    /// 0 to 1.
    private(set) var intensity: Double = 0

    @ObservationIgnored private let levelMeter: AudioLevelMeter
    @ObservationIgnored private let smoother = LevelSmoother(attack: 0.06, release: 0.4)
    @ObservationIgnored private var task: Task<Void, Never>?

    init(levelMeter: AudioLevelMeter) {
        self.levelMeter = levelMeter
    }

    /// - Parameter followsVoice: Whether to follow the voice level or only breathe.
    func run(followsVoice: Bool) {
        task?.cancel()
        let start = Date()
        task = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let now = Date()
                let seconds = now.timeIntervalSince(start)
                let breath = 0.5 + 0.5 * sin(seconds * 2 * .pi / 1.6)
                if followsVoice {
                    let level = self.smoother.next(target: Double(self.levelMeter.level), at: now)
                    self.intensity = min(1, 0.25 + 0.15 * breath + 0.75 * level)
                } else {
                    self.intensity = 0.2 + 0.5 * breath
                }
                // About 20 frames a second is smooth enough for a 16 pt icon.
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        intensity = 0
    }
}
