import Foundation

/// Smooths the raw voice level for display: rises quickly, falls slowly, so the glow
/// follows speech without flickering.
final class LevelSmoother {
    private var value: Double = 0
    private var lastUpdate: Date?

    /// Time constants in seconds.
    private let attack: Double
    private let release: Double

    init(attack: Double = 0.05, release: Double = 0.35) {
        self.attack = attack
        self.release = release
    }

    func next(target: Double, at date: Date) -> Double {
        let elapsed = lastUpdate.map { max(date.timeIntervalSince($0), 0) } ?? 0
        lastUpdate = date
        let timeConstant = target > value ? attack : release
        let factor = timeConstant > 0 ? 1 - exp(-elapsed / timeConstant) : 1
        value += (target - value) * factor
        return value
    }
}
