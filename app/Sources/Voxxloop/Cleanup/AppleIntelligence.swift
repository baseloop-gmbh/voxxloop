import Foundation

#if canImport(FoundationModels)
    import FoundationModels
#endif

/// Whether Apple's model on this Mac can be used right now.
enum AppleIntelligence {
    /// System Settings > Apple Intelligence & Siri, where it is switched on.
    static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.Siri-Settings.extension")

    /// What the history calls Apple's model; Apple gives it no other name.
    static let modelName = "Apple Intelligence"

    /// `nil` when the model is ready.
    static var issue: AppleIntelligenceIssue? {
        #if canImport(FoundationModels)
            guard #available(macOS 26.0, *) else { return .needsNewerSystem }
            switch SystemLanguageModel.default.availability {
            case .available: return nil
            case .unavailable(.deviceNotEligible): return .deviceNotEligible
            case .unavailable(.appleIntelligenceNotEnabled): return .notEnabled
            case .unavailable(.modelNotReady): return .modelNotReady
            // A reason a later macOS adds: not usable now, and it may yet become so.
            case .unavailable: return .modelNotReady
            }
        #else
            return .needsNewerSystem
        #endif
    }
}
