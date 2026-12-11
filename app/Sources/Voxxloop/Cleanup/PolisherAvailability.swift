enum PolisherAvailability: Equatable, Sendable {
    /// The user switched cleanup off.
    case disabled
    /// Switched on, but there is no API key yet.
    case noAPIKey
    case ready
}
