/// Whether cleanup can run, and if not, why (SPEC section 5, Backends). Everything but
/// `ready` leaves the transcript as it was said.
enum PolisherAvailability: Equatable, Sendable {
    /// The user switched cleanup off.
    case disabled
    /// Switched on, but there is no API key yet.
    case noAPIKey
    case ready
    /// The cleanup model for this Mac has not been downloaded.
    case modelNotDownloaded
    /// The cleanup model is being downloaded; progress from 0 to 1.
    case downloading(Double)
    case appleIntelligenceUnavailable(AppleIntelligenceIssue)
    /// "Local only" is on, the mode asks for the API, and no backend on this Mac is
    /// chosen to take its place.
    case blockedByLocalOnly
    /// Asked to write a text, which no backend on this Mac does, or to run a quick
    /// action with Apple's model, which does not run them.
    case needsAPIBackend
}
