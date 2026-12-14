import Foundation
import Observation

/// The cleanup settings: on or off, and which models for cleanup and for writing. The
/// API key is not here; it lives in the Keychain only.
@MainActor
@Observable
final class CleanupSettings {
    /// The default model for cleanup and writing (SPEC section 5). The only place a model
    /// ID is written.
    static let defaultModel = "claude-haiku-5-5"

    private static let enabledKey = "cleanupEnabled"
    private static let modelKey = "cleanupModel"
    private static let writingModelKey = "writingModel"
    private static let showsChangesKey = "showsCleanupChanges"

    var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Self.enabledKey) }
    }

    /// Whether the changes of cleanup open by themselves after a dictation, above the
    /// capsule that offers to take them back (SPEC section 5, Taking cleanup back).
    var showsChanges: Bool {
        didSet { defaults.set(showsChanges, forKey: Self.showsChangesKey) }
    }

    /// As typed by the user; may be empty.
    var model: String {
        didSet { defaults.set(model, forKey: Self.modelKey) }
    }

    /// For replies, rewrites and writing from an instruction; may be empty.
    var writingModel: String {
        didSet { defaults.set(writingModel, forKey: Self.writingModelKey) }
    }

    /// The model to use: the user's choice, or the default if that is empty.
    var effectiveModel: String {
        Self.effective(model)
    }

    /// The writing model to use, unless the mode names its own.
    var effectiveWritingModel: String {
        Self.effective(writingModel)
    }

    private static func effective(_ model: String) -> String {
        let trimmed = model.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultModel : trimmed
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.isEnabled = defaults.object(forKey: Self.enabledKey) as? Bool ?? true
        self.showsChanges = defaults.object(forKey: Self.showsChangesKey) as? Bool ?? true
        self.model = defaults.string(forKey: Self.modelKey) ?? Self.defaultModel
        self.writingModel = defaults.string(forKey: Self.writingModelKey) ?? Self.defaultModel
    }
}
