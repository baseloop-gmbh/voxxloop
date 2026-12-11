/// Where the speech model is between app launch and the first dictation.
enum TranscriberStatus: Equatable, Sendable {
    case notPrepared
    /// Download progress from 0 to 1.
    case downloading(Double)
    case loading
    case ready
    /// A short, user-facing sentence.
    case failed(String)
}
