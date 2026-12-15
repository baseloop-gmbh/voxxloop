/// Why Apple's model on this Mac cannot be used.
enum AppleIntelligenceIssue: Equatable, Sendable {
    /// The Mac does not support Apple Intelligence.
    case deviceNotEligible
    /// Apple Intelligence is switched off in System Settings.
    case notEnabled
    /// macOS is still downloading or preparing the model.
    case modelNotReady
    /// The model needs macOS 26 or later.
    case needsNewerSystem
}
