import Foundation
import Observation

/// The cleanup settings: on or off, and which model. The API key is not here; it lives
/// in the Keychain only.
@MainActor
@Observable
final class CleanupSettings {
    /// The default cleanup model (SPEC section 5). The only place a model ID is written.
    static let defaultModel = "claude-haiku-5-5"

    private static let enabledKey = "cleanupEnabled"
    private static let modelKey = "cleanupModel"

    var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Self.enabledKey) }
    }

    /// As typed by the user; may be empty.
    var model: String {
        didSet { defaults.set(model, forKey: Self.modelKey) }
    }

    /// The model to use: the user's choice, or the default if that is empty.
    var effectiveModel: String {
        let trimmed = model.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? Self.defaultModel : trimmed
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.isEnabled = defaults.object(forKey: Self.enabledKey) as? Bool ?? true
        self.model = defaults.string(forKey: Self.modelKey) ?? Self.defaultModel
    }
}
