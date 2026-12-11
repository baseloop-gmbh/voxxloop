import Foundation
import Observation

/// Settings without a section of their own: the spoken language and whether the
/// first-launch guide has been completed.
@MainActor
@Observable
final class GeneralSettings {
    private static let languageKey = "language"
    private static let onboardingKey = "onboardingCompleted"

    /// `nil` lets the speech model detect the language.
    var language: Language? {
        didSet { defaults.set(language?.rawValue, forKey: Self.languageKey) }
    }

    var hasCompletedOnboarding: Bool {
        didSet { defaults.set(hasCompletedOnboarding, forKey: Self.onboardingKey) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.language = defaults.string(forKey: Self.languageKey).flatMap(Language.init(rawValue:))
        self.hasCompletedOnboarding = defaults.bool(forKey: Self.onboardingKey)
    }
}
