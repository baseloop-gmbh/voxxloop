/// What listening for a spoken correction gave.
enum SpokenInputResult: Equatable, Sendable {
    case transcript(String)
    /// Ended with Escape.
    case cancelled
    /// A short, user-facing sentence.
    case failed(String)
}
